import { describe, expect, it } from 'vitest';

import { isRichTextEmpty, isStageImageRef, normaliseRichText, toRichHtml } from './rich-text';

const sha = 'a'.repeat(64);
const project = '4c9663a6-efaa-4129-91a9-59a0445105e2';

describe('rich text fields', () => {
  it('keeps the paragraphs and line breaks of notes saved as plain text', () => {
    expect(toRichHtml('First line\nsecond line\n\nNext <para> & more')).toBe('<p>First line<br>second line</p><p>Next &lt;para&gt; &amp; more</p>');
  });
  it('leaves formatted notes unchanged', () => {
    expect(toRichHtml('<p><strong>Bold</strong> idea</p>')).toBe('<p><strong>Bold</strong> idea</p>');
  });
  it('stores an empty editor as an empty field', () => {
    expect(normaliseRichText('<p></p>')).toBe('');
    expect(normaliseRichText('<p>&nbsp;</p><p><br></p>')).toBe('');
  });
  it('treats a field holding only an image or a table as filled', () => {
    expect(isRichTextEmpty(`<img data-stage-path="x">`)).toBe(false);
    expect(isRichTextEmpty('<table><tbody><tr><td></td></tr></tbody></table>')).toBe(false);
  });
  it('shows only images held as private stage files with a matching hash', () => {
    expect(isStageImageRef(`projects/${project}/concept/${sha}/image.png`, sha)).toBe(true);
    expect(isStageImageRef(`projects/${project}/concept/${sha}/image.png`, 'b'.repeat(64))).toBe(false);
    expect(isStageImageRef('https://example.com/tracker.png', sha)).toBe(false);
    expect(isStageImageRef(`projects/${project}/evidence/${sha}/image.png`, sha)).toBe(false);
  });
});
