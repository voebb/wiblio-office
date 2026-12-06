# frozen_string_literal: true

module ::DiscourseNextcloudOffice
  class DraftLifecycle
    MARKER = %r{/nextcloud-office/draft-ref/[a-zA-Z0-9_-]+}

    def initialize(configuration, user:, payload:, target:)
      folder = SiteSetting.nextcloud_office_private_draft_folder
      if !folder.match?(/\A[A-Za-z0-9_-]{1,80}\z/) ||
           configuration.folder.split("/").first&.casecmp?(folder)
        raise RequestError.new(:draft_storage_unavailable, status: :service_unavailable)
      end

      @user = user
      @payload = payload
      @context = {
        "draft_key" => payload.draft_key,
        "target" => target,
        "origin" => configuration.base_url,
        "owner" => configuration.username,
        "folder" => folder,
      }
      draft_configuration =
        Configuration.new(
          base_url: configuration.base_url,
          username: configuration.username,
          app_password: configuration.app_password,
          folder: folder,
        )
      @webdav = Webdav.new(draft_configuration)
      @shares = Shares.new(draft_configuration)
    end

    def prepare(document, source)
      synchronize do
        digest = Digest::SHA256.file(source.path).hexdigest
        context = @context.merge("digest" => digest, "protected" => @payload.protected_share)
        operation =
          Operation.claim!(
            user: @user,
            payload: document,
            fingerprint: Operation.fingerprint(document, digest: digest, target: context),
            target_path: @webdav.allocate_path(document.file_name),
            draft_context: context,
          )
        conflict! unless operation.draft_context == context
        if operation.state == "pending"
          ensure_private!("/", "/#{@context.fetch("folder")}")
          operation.update!(state: "unknown")
          metadata =
            @webdav.create!(operation.target_path, source: source, file_type: operation.file_type)
          operation.update!(state: "file_created", etag: metadata.fetch(:etag))
        end
        unknown! if operation.state == "unknown"
        conflict! unless operation.state == "file_created"

        { success: true, operation_key: operation.operation_key, file_name: operation.file_name }
      end
    end

    def publish
      synchronize do
        operation = load_operation!
        conflict! if %w[file_created publishing completed].exclude?(operation.state)
        password = @payload.share_password
        fingerprint =
          OpenSSL::HMAC.hexdigest(
            "SHA256",
            Rails.application.key_generator.generate_key(
              "discourse-nextcloud-office/draft-password",
              32,
            ),
            password.to_s,
          )
        if operation.state != "file_created"
          conflict! unless operation.draft_share_fingerprint == fingerprint
          return operation.result if operation.state == "completed"

          share = @shares.find(operation.target_path, password_required: password.present?)
          unknown! unless share
          return operation.complete!(share)
        end

        if operation.draft_context.fetch("protected") && password.blank?
          raise RequestError.new(:draft_password_required, status: :unprocessable_entity)
        end
        @shares.check_password_policy!(password)
        operation.update!(state: "publishing", draft_share_fingerprint: fingerprint)
        operation.complete!(@shares.create!(operation.target_path, password: password))
      end
    end

    def discard
      synchronize do
        operation = load_operation!
        unknown! if operation.state == "unknown"
        conflict! if %w[file_created discarding discarded].exclude?(operation.state)
        return { success: true } if operation.state == "discarded"

        proof = @webdav.checksum(operation.target_path)
        if proof
          if proof[:digest] != operation.draft_context.fetch("digest") || proof[:etag].blank? ||
               (operation.etag.present? && operation.etag != proof[:etag])
            conflict!
          end
          ensure_private!("/", "/#{@context.fetch("folder")}", operation.target_path)
          operation.update!(state: "discarding")
          @webdav.delete_private_draft!(operation.target_path, etag: proof[:etag])
          unknown! if @webdav.stat(operation.target_path)
        end
        operation.update!(state: "discarded")
        { success: true }
      end
    end

    private

    def load_operation!
      operation = Operation.find_by(user_id: @user.id, operation_key: @payload.operation_key)
      if operation&.draft_context.blank?
        raise RequestError.new(:operation_not_found, status: :not_found)
      end
      conflict! unless operation.draft_context.slice(*@context.keys) == @context
      operation
    end

    def ensure_private!(*paths)
      unless paths.all? { |path| @shares.unshared?(path) }
        raise RequestError.new(:draft_storage_unavailable, status: :service_unavailable)
      end
    end

    def synchronize(&block)
      key = Digest::SHA256.hexdigest(@payload.operation_key)
      lock = "office-operation:#{@user.id}:#{key}"
      # Use the same lock as the existing operation runner. Persist the mutation
      # intent before remote I/O so timeout or process loss cannot reverse it.
      Timeout.timeout(OperationRunner::MAX_SECONDS) do
        DistributedMutex.synchronize(lock, validity: OperationRunner::MAX_SECONDS + 10, &block)
      end
    rescue NextcloudError => error
      raise RequestError.new(
              :operation_unknown,
              status: :bad_gateway,
              diagnostic_code: error.error_code,
            ),
            cause: nil
    rescue Timeout::Error
      raise RequestError.new(
              :operation_unknown,
              status: :gateway_timeout,
              diagnostic_code: :operation_timeout,
            ),
            cause: nil
    end

    def conflict!
      raise RequestError.new(:operation_conflict, status: :conflict)
    end

    def unknown!
      raise RequestError.new(:operation_unknown, status: :bad_gateway)
    end
  end
end
