export default {
  resource: "user.userActivity",

  map() {
    this.route("officeFiles", { path: "files" });
  },
};
