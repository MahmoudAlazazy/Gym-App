"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.sniffMatches = sniffMatches;
/**
 * Does the bytes on disk actually look like the type the client claimed?
 *
 * The multipart part carries a Content-Type the caller chooses, so on its own
 * it is a label, not a fact. These are the leading bytes each allowed format
 * starts with; a file whose header disagrees with its label is refused rather
 * than stored and served back under the wrong type.
 */
function sniffMatches(mime, buffer) {
    if (!buffer || buffer.length < 4)
        return false;
    const head = buffer.subarray(0, 32);
    switch (mime) {
        case 'image/jpeg':
            return head[0] === 0xff && head[1] === 0xd8 && head[2] === 0xff;
        case 'image/png':
            return (head[0] === 0x89 && head[1] === 0x50 && head[2] === 0x4e && head[3] === 0x47 &&
                head[4] === 0x0d && head[5] === 0x0a && head[6] === 0x1a && head[7] === 0x0a);
        case 'image/webp':
            return head.toString('latin1', 0, 4) === 'RIFF' && head.toString('latin1', 8, 12) === 'WEBP';
        case 'image/heic':
            return isIsoBmff(head) && /heic|heix|hevc|hevx|mif1|msf1/.test(head.toString('latin1', 8, 12));
        case 'video/mp4':
        case 'video/quicktime':
            return isIsoBmff(head) && /isom|iso2|mp41|mp42|avc1|qt {2}|M4V|mmp4/.test(head.toString('latin1', 8, 12));
        case 'application/pdf':
            return head.toString('latin1', 0, 5) === '%PDF-';
        default:
            return false;
    }
}
/** ISO base media files (mp4, mov, heic) put 'ftyp' at offset 4. */
function isIsoBmff(head) {
    return head.length >= 12 && head.toString('latin1', 4, 8) === 'ftyp';
}
