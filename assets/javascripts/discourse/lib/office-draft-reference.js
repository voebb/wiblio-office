const DRAFT_PATH = "/nextcloud-office/draft-ref/";
const DRAFT_LINK =
  /\[([^\]\r\n]+)\]\(<?(?:https?:\/\/[^/\s)]+)?\/nextcloud-office\/draft-ref\/([a-zA-Z0-9_-]{1,128})>?\)/g;

export function officeDraftReference(result) {
  const name = result.file_name.replaceAll(/[\[\]\\]/g, "");
  return `\n\n[${name}](${DRAFT_PATH}${result.operation_key})\n\n`;
}

export function officeDrafts(reply) {
  const drafts = new Map();
  for (const [reference, name, key] of (reply ?? "").matchAll(DRAFT_LINK)) {
    if (!drafts.has(key)) {
      drafts.set(key, { key, name, references: [] });
    }
    drafts.get(key).references.push(reference);
  }
  return [...drafts.values()];
}

export function replaceOfficeDraft(model, draft, replacement) {
  let reply = model.reply;
  for (const reference of draft.references) {
    reply = reply.replaceAll(reference, () => replacement);
  }
  model.set("reply", reply);
}
