/// The type of an upload, from its extension.
///
/// The API refuses a file that arrives as `application/octet-stream`, so every
/// upload says what it is. One table, used by every upload in the app.
String? mimeForExtension(String? extension) {
  switch ((extension ?? '').toLowerCase().replaceAll('.', '')) {
    case 'jpg':
    case 'jpeg':
      return 'image/jpeg';
    case 'png':
      return 'image/png';
    case 'webp':
      return 'image/webp';
    case 'heic':
      return 'image/heic';
    case 'mp4':
      return 'video/mp4';
    case 'mov':
      return 'video/quicktime';
    case 'pdf':
      return 'application/pdf';
    default:
      return null;
  }
}
