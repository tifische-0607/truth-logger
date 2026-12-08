/** Rich text shared by every formatted field: one allow-list and one image reference shape. */

export const RICH_TEXT_MAX_CHARS = 200000;
/** Each field takes up to this many words; the box itself stays a fixed size and scrolls. */
export const RICH_TEXT_MAX_WORDS = 3000;
export const INLINE_IMAGE_DESCRIPTION = 'inline_image';

/** Formatting kept on paste and on save; everything else is dropped. */
export const RICH_TEXT_TAGS = [
  'p', 'br', 'strong', 'b', 'em', 'i', 'u', 's', 'h2', 'h3', 'h4', 'ul', 'ol', 'li', 'blockquote', 'code', 'pre',
  'a', 'img', 'hr', 'table', 'thead', 'tbody', 'tr', 'th', 'td', 'colgroup', 'col',
] as const;
export const RICH_TEXT_ATTRS = ['href', 'alt', 'colspan', 'rowspan', 'colwidth', 'data-stage-path', 'data-sha256'] as const;

const STAGE_IMAGE_PATH = /^projects\/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\/(concept|proposal)\/([0-9a-f]{64})\/[\w.-]+$/;

/** An image is shown only when it points at a private, hash-qualified stage file whose path carries the same hash. */
export function isStageImageRef(path: string | null | undefined, sha256: string | null | undefined): boolean {
  const match = path ? STAGE_IMAGE_PATH.exec(path) : null;
  return !!match && match[2] === sha256;
}

function escapeHtml(text: string): string {
  return text.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
}

export function looksLikeHtml(value: string): boolean {
  return /<\/?(p|br|h[1-6]|ul|ol|li|strong|em|u|s|b|i|blockquote|pre|code|a|img|table|hr)\b[^>]*>/i.test(value);
}

/** Notes saved before rich text were plain; keep their paragraphs and line breaks. */
export function toRichHtml(value: string | null | undefined): string {
  const text = value ?? '';
  if (!text.trim()) return '';
  if (looksLikeHtml(text)) return text;
  return text.trim().split(/\n{2,}/).map((block) => `<p>${escapeHtml(block).replace(/\n/g, '<br>')}</p>`).join('');
}

/** True when nothing would be seen: no text, no image, no table, no rule. */
export function isRichTextEmpty(html: string | null | undefined): boolean {
  const value = html ?? '';
  if (/<(img|table|hr)\b/i.test(value)) return false;
  return value.replace(/<[^>]*>/g, '').replace(/&nbsp;/g, ' ').trim() === '';
}

/** An empty editor still yields markup; store an empty field instead. */
export function normaliseRichText(html: string | null | undefined): string {
  return isRichTextEmpty(html) ? '' : (html ?? '').trim();
}

/** Words a reader would see; markup and images do not count. */
export function countRichTextWords(html: string | null | undefined): number {
  const text = (html ?? '').replace(/<[^>]*>/g, ' ').replace(/&nbsp;/g, ' ').replace(/&[a-z#0-9]+;/gi, 'x').trim();
  return text ? text.split(/\s+/).length : 0;
}
