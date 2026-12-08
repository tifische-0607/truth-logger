import DOMPurify from 'dompurify';

import { supabase } from '@/integrations/supabase/client';
import { sha256Hex } from '@/lib/engagement-outputs';
import { STAGE_FILE_BUCKET } from '@/lib/project-stage-docs';
import { RICH_TEXT_ATTRS, RICH_TEXT_TAGS, isStageImageRef } from '@/lib/rich-text';

const cache = new Map<string, Promise<string>>();

/** Private image bytes are re-hashed against the recorded SHA-256 before any pixel is shown. */
export function stageImageUrl(path: string, sha256: string): Promise<string> {
  const hit = cache.get(path);
  if (hit) return hit;
  const next = (async () => {
    if (!isStageImageRef(path, sha256)) throw new Error('Image reference is not a stage file.');
    const { data, error } = await supabase.storage.from(STAGE_FILE_BUCKET).download(path);
    if (error || !data) throw error ?? new Error('Image unavailable.');
    if ((await sha256Hex(await data.arrayBuffer())) !== sha256) throw new Error('Blocked: image SHA-256 does not match the record.');
    return URL.createObjectURL(data);
  })();
  next.catch(() => cache.delete(path));
  cache.set(path, next);
  return next;
}

/** Fills an <img data-stage-path> element once its bytes are verified. */
export function hydrateStageImage(img: HTMLImageElement): void {
  const path = img.getAttribute('data-stage-path') ?? '';
  const sha = img.getAttribute('data-sha256') ?? '';
  if (img.dataset['loaded'] === path) return;
  img.dataset['loaded'] = path;
  if (!img.alt) img.alt = 'Inserted image';
  stageImageUrl(path, sha).then(
    (url) => { img.src = url; },
    (e: unknown) => { img.alt = e instanceof Error ? e.message : 'Image unavailable.'; img.dataset['failed'] = 'true'; },
  );
}

let purifier: ReturnType<typeof DOMPurify> | null = null;

/** Browser only. Keeps the allowed formatting, drops scripts, styles and any image that is not a private stage file. */
export function sanitizeRichText(html: string): string {
  if (typeof window === 'undefined') return '';
  if (!purifier) {
    purifier = DOMPurify(window);
    purifier.addHook('afterSanitizeAttributes', (node) => {
      if (node.nodeName === 'A') { node.setAttribute('target', '_blank'); node.setAttribute('rel', 'noopener noreferrer nofollow'); }
      if (node.nodeName === 'IMG' && !isStageImageRef(node.getAttribute('data-stage-path'), node.getAttribute('data-sha256'))) node.remove();
    });
  }
  return purifier.sanitize(html, { ALLOWED_TAGS: [...RICH_TEXT_TAGS], ALLOWED_ATTR: [...RICH_TEXT_ATTRS, 'target', 'rel'], ALLOW_DATA_ATTR: false });
}
