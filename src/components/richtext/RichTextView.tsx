import { useEffect, useMemo, useRef } from 'react';

import { hydrateStageImage, sanitizeRichText } from '@/components/richtext/stage-image';
import { toRichHtml } from '@/lib/rich-text';

/** Read-only rich text; markup is sanitised on every render, not trusted from storage. */
export function RichTextView({ value }: { value: string }) {
  const ref = useRef<HTMLDivElement>(null);
  const html = useMemo(() => sanitizeRichText(toRichHtml(value)), [value]);
  useEffect(() => {
    ref.current?.querySelectorAll<HTMLImageElement>('img[data-stage-path]').forEach(hydrateStageImage);
  }, [html]);
  return <div ref={ref} className="rich-text" dangerouslySetInnerHTML={{ __html: html }} />;
}
