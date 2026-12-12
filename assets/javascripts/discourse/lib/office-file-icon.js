export function officeFileIcon(fileType) {
  switch (fileType) {
    case "xlsx":
    case "ods":
      return "table";
    case "pptx":
    case "odp":
      return "desktop";
    default:
      return "file";
  }
}
