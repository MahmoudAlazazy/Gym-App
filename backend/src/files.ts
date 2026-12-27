/**
 * Does the bytes on disk actually look like the type the client claimed?
 *
 * The multipart part carries a Content-Type the caller chooses, so on its own
 * it is a label, not a fact. These are the leading bytes each allowed format
 * starts with; a file whose header disagrees with its label is refused rather
 * than stored and served back under the wrong type.
 */
/**
 * The type of a file, read from its own bytes.
 *
 * A phone does not always label what it sends: Flutter's multipart writer
 * defaults to application/octet-stream, and some pickers send no type at all.
 * Refusing those files because the label is missing is refusing the file the
 * client actually has, so the bytes decide, and the extension is the last word
 * when even they are ambiguous.
 */
export function detectMime(buffer: Buffer, filename?: string): string | null {
  if (!buffer || buffer.length < 4) return null;
  const head = buffer.subarray(0, 32);
  const isoBmff = isIsoBmff(head);
  const brand = head.toString('latin1', 8, 12);
  if (head[0] === 0xff && head[1] === 0xd8 && head[2] === 0xff) return 'image/jpeg';
  if (
    head[0] === 0x89 && head[1] === 0x50 && head[2] === 0x4e && head[3] === 0x47 &&
    head[4] === 0x0d && head[5] === 0x0a && head[6] === 0x1a && head[7] === 0x0a
  ) return 'image/png';
  if (head.toString('latin1', 0, 4) === 'RIFF' && head.toString('latin1', 8, 12) === 'WEBP') return 'image/webp';
  if (head.toString('latin1', 0, 5) === '%PDF-') return 'application/pdf';
  if (isoBmff && /heic|heix|hevc|hevx|mif1|msf1/.test(brand)) return 'image/heic';
  // A voice note recorded on a phone is an MP4 container with an audio brand.
  // Without this it read as video/mp4 and the chat stored it as a clip.
  if (isoBmff && /M4A |M4B |F4A /.test(brand)) return 'audio/mp4';
  // Android's recorder writes AAC into an MP4 whose brand is the generic
  // 'isom', so the bytes alone cannot tell a voice note from a clip. The name
  // can, and it is the caller's own statement about the file: .m4a is audio.
  const nameExt = (filename ?? '').toLowerCase().split('.').pop() ?? '';
  if (isoBmff && (nameExt === 'm4a' || nameExt === 'aac')) return 'audio/mp4';
  if (head.toString('latin1', 0, 3) === 'ID3' || (head[0] === 0xff && (head[1]! & 0xe0) === 0xe0)) return 'audio/mpeg';
  if (isoBmff && /isom|iso2|mp41|mp42|avc1|qt {2}|M4V|mmp4/.test(brand)) {
    return /qt {2}/.test(brand) ? 'video/quicktime' : 'video/mp4';
  }
  // Last word: what the name says, for the containers the bytes do not name.
  const ext = (filename ?? '').toLowerCase().split('.').pop() ?? '';
  switch (ext) {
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
    case 'm4v':
      return 'video/mp4';
    case 'mov':
      return 'video/quicktime';
    case 'pdf':
      return 'application/pdf';
    case 'm4a':
    case 'aac':
      return 'audio/mp4';
    case 'mp3':
      return 'audio/mpeg';
    default:
      return null;
  }
}

export function sniffMatches(mime: string, buffer: Buffer): boolean {
  if (!buffer || buffer.length < 4) return false;
  const head = buffer.subarray(0, 32);

  switch (mime) {
    case 'image/jpeg':
      return head[0] === 0xff && head[1] === 0xd8 && head[2] === 0xff;
    case 'image/png':
      return (
        head[0] === 0x89 && head[1] === 0x50 && head[2] === 0x4e && head[3] === 0x47 &&
        head[4] === 0x0d && head[5] === 0x0a && head[6] === 0x1a && head[7] === 0x0a
      );
    case 'image/webp':
      return head.toString('latin1', 0, 4) === 'RIFF' && head.toString('latin1', 8, 12) === 'WEBP';
    case 'image/heic':
      return isIsoBmff(head) && /heic|heix|hevc|hevx|mif1|msf1/.test(head.toString('latin1', 8, 12));
    case 'video/mp4':
    case 'video/quicktime':
      return isIsoBmff(head) && /isom|iso2|mp41|mp42|avc1|qt {2}|M4V|mmp4/.test(head.toString('latin1', 8, 12));
    case 'audio/mp4': {
      if (!isIsoBmff(head)) return false;
      // The brand list, major and compatible: 'M4A ' from iOS, 'isom'/'mp41'
      // from Android's MPEG4Writer and from ffmpeg. A clip's list carries
      // 'avc1', and that is the one brand an audio note never has.
      const brands = head.toString('latin1', 8, 32);
      if (/avc1|qt {2}/.test(brands)) return false;
      return /M4A |M4B |F4A |isom|iso2|mp41|mp42/.test(brands);
    }
    case 'audio/mpeg':
      return head.toString('latin1', 0, 3) === 'ID3' || (head[0] === 0xff && (head[1]! & 0xe0) === 0xe0);
    case 'application/pdf':
      return head.toString('latin1', 0, 5) === '%PDF-';
    default:
      return false;
  }
}

/** ISO base media files (mp4, mov, heic) put 'ftyp' at offset 4. */
function isIsoBmff(head: Buffer): boolean {
  return head.length >= 12 && head.toString('latin1', 4, 8) === 'ftyp';
}
