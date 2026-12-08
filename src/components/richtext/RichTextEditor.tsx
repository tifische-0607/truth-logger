import Image from '@tiptap/extension-image';
import { TableKit } from '@tiptap/extension-table';
import { EditorContent, useEditor, useEditorState, type Editor } from '@tiptap/react';
import StarterKit from '@tiptap/starter-kit';
import {
  Bold, Heading2, Heading3, ImagePlus, Italic, Link2, List, ListOrdered, Loader2, Quote, Redo2, Strikethrough, Table as TableIcon,
  Underline as UnderlineIcon, Undo2,
} from 'lucide-react';
import { useRef, useState, type ReactNode } from 'react';
import { toast } from 'sonner';

import { hydrateStageImage } from '@/components/richtext/stage-image';
import { RICH_TEXT_MAX_WORDS, countRichTextWords, toRichHtml } from '@/lib/rich-text';

export type InlineImage = { path: string; sha256: string };
export type InlineImageUpload = (file: File) => Promise<InlineImage>;

/** Images are stored as references to private stage files, never as embedded bytes or outside links. */
const StageImage = Image.extend({
  addAttributes() {
    return {
      path: { default: null, parseHTML: (el: HTMLElement) => el.getAttribute('data-stage-path'), renderHTML: (a: { path?: string | null }) => (a.path ? { 'data-stage-path': a.path } : {}) },
      sha256: { default: null, parseHTML: (el: HTMLElement) => el.getAttribute('data-sha256'), renderHTML: (a: { sha256?: string | null }) => (a.sha256 ? { 'data-sha256': a.sha256 } : {}) },
      alt: { default: null },
    };
  },
  parseHTML() { return [{ tag: 'img[data-stage-path]' }]; },
  addNodeView() {
    return ({ node }) => {
      const dom = document.createElement('img');
      dom.setAttribute('data-stage-path', String(node.attrs['path'] ?? ''));
      dom.setAttribute('data-sha256', String(node.attrs['sha256'] ?? ''));
      if (node.attrs['alt']) dom.alt = String(node.attrs['alt']);
      hydrateStageImage(dom);
      return { dom };
    };
  },
});

function imageFiles(list: FileList | null | undefined): File[] {
  return Array.from(list ?? []).filter((f) => f.type.startsWith('image/'));
}

async function dataUrlToFile(src: string, index: number): Promise<File> {
  const blob = await (await fetch(src)).blob();
  const ext = (blob.type.split('/')[1] ?? 'png').replace('jpeg', 'jpg').replace(/[^a-z0-9]/g, '');
  return new File([blob], `pasted-image-${index + 1}.${ext}`, { type: blob.type });
}

export function RichTextEditor({ label, value, onChange, uploadImage }: {
  label: string; value: string; onChange: (html: string) => void; uploadImage: InlineImageUpload;
}) {
  const [busy, setBusy] = useState(0);
  const picker = useRef<HTMLInputElement>(null);
  const upload = useRef(uploadImage);
  upload.current = uploadImage;
  const editorRef = useRef<Editor | null>(null);

  const track = async (work: () => Promise<void>) => {
    setBusy((n) => n + 1);
    try { await work(); } catch (e) { toast.error(e instanceof Error ? e.message : 'The image could not be added.', { duration: 12000 }); } finally { setBusy((n) => n - 1); }
  };
  const insertFiles = (list: File[]) => track(async () => {
    for (const file of list) {
      const image = await upload.current(file);
      editorRef.current?.chain().focus().insertContent({ type: 'image', attrs: { path: image.path, sha256: image.sha256, alt: file.name } }).run();
    }
  });
  /** Pasted documents can carry images as embedded data; each becomes a private stage file. */
  const insertHtmlWithEmbeddedImages = (html: string) => track(async () => {
    const doc = new DOMParser().parseFromString(html, 'text/html');
    const embedded = Array.from(doc.querySelectorAll<HTMLImageElement>('img[src^="data:image/"]'));
    for (const [i, img] of embedded.entries()) {
      const image = await upload.current(await dataUrlToFile(img.getAttribute('src') ?? '', i));
      img.removeAttribute('src');
      img.setAttribute('data-stage-path', image.path);
      img.setAttribute('data-sha256', image.sha256);
    }
    editorRef.current?.chain().focus().insertContent(doc.body.innerHTML).run();
  });

  const editor = useEditor({
    immediatelyRender: false,
    extensions: [
      StarterKit.configure({ heading: { levels: [2, 3, 4] }, link: { openOnClick: false, autolink: true, protocols: ['http', 'https', 'mailto'] } }),
      StageImage.configure({ inline: false }),
      TableKit.configure({ table: { resizable: false } }),
    ],
    content: toRichHtml(value),
    editorProps: {
      attributes: { class: 'rich-text rich-text-editor', role: 'textbox', 'aria-multiline': 'true', 'aria-label': label },
      handlePaste: (_view, event) => {
        const html = event.clipboardData?.getData('text/html') ?? '';
        if (html.includes('data:image/')) { void insertHtmlWithEmbeddedImages(html); return true; }
        const files = imageFiles(event.clipboardData?.files);
        const hasText = html.replace(/<[^>]*>/g, '').trim() !== '' || (!html && (event.clipboardData?.getData('text/plain') ?? '').trim() !== '');
        if (files.length && !hasText) { void insertFiles(files); return true; }
        return false;
      },
      handleDrop: (_view, event) => {
        const files = imageFiles(event.dataTransfer?.files);
        if (!files.length) return false;
        event.preventDefault();
        void insertFiles(files);
        return true;
      },
    },
    onUpdate: ({ editor: e }) => onChange(e.getHTML()),
  });
  editorRef.current = editor;

  const on = useEditorState({
    editor,
    selector: ({ editor: e }) => ({
      bold: !!e?.isActive('bold'), italic: !!e?.isActive('italic'), underline: !!e?.isActive('underline'), strike: !!e?.isActive('strike'),
      h2: !!e?.isActive('heading', { level: 2 }), h3: !!e?.isActive('heading', { level: 3 }), bullets: !!e?.isActive('bulletList'),
      numbers: !!e?.isActive('orderedList'), quote: !!e?.isActive('blockquote'), link: !!e?.isActive('link'),
    }),
  });

  const words = countRichTextWords(value);

  const setLink = () => {
    if (!editor) return;
    const current = (editor.getAttributes('link')['href'] as string | undefined) ?? '';
    const href = window.prompt('Link address (leave empty to remove the link)', current || 'https://');
    if (href === null) return;
    const clean = href.trim();
    if (!clean || clean === 'https://') { editor.chain().focus().extendMarkRange('link').unsetLink().run(); return; }
    if (!/^(https?:\/\/|mailto:)/i.test(clean)) { toast.error('Links must start with https://, http:// or mailto:'); return; }
    editor.chain().focus().extendMarkRange('link').setLink({ href: clean }).run();
  };

  const tool = (name: string, active: boolean, run: () => void, icon: ReactNode) => (
    <button
      key={name} type="button" title={name} aria-label={`${name} — ${label}`} aria-pressed={active} disabled={!editor}
      onMouseDown={(e) => e.preventDefault()} onClick={run}
      className={`hover:bg-accent hover:text-accent-foreground focus-visible:ring-ring inline-flex size-11 shrink-0 items-center justify-center rounded-md outline-none focus-visible:ring-2 disabled:opacity-50 ${active ? 'bg-accent text-accent-foreground' : ''}`}
    >{icon}</button>
  );

  return (
    <div className="border-input bg-background focus-within:ring-ring rounded-md border focus-within:ring-2">
      <div role="toolbar" aria-label={`Formatting for ${label}`} className="flex flex-wrap gap-0.5 border-b p-1">
        {tool('Bold', !!on?.bold, () => editor?.chain().focus().toggleBold().run(), <Bold className="size-4" />)}
        {tool('Italic', !!on?.italic, () => editor?.chain().focus().toggleItalic().run(), <Italic className="size-4" />)}
        {tool('Underline', !!on?.underline, () => editor?.chain().focus().toggleUnderline().run(), <UnderlineIcon className="size-4" />)}
        {tool('Strikethrough', !!on?.strike, () => editor?.chain().focus().toggleStrike().run(), <Strikethrough className="size-4" />)}
        {tool('Heading', !!on?.h2, () => editor?.chain().focus().toggleHeading({ level: 2 }).run(), <Heading2 className="size-4" />)}
        {tool('Subheading', !!on?.h3, () => editor?.chain().focus().toggleHeading({ level: 3 }).run(), <Heading3 className="size-4" />)}
        {tool('Bulleted list', !!on?.bullets, () => editor?.chain().focus().toggleBulletList().run(), <List className="size-4" />)}
        {tool('Numbered list', !!on?.numbers, () => editor?.chain().focus().toggleOrderedList().run(), <ListOrdered className="size-4" />)}
        {tool('Quote', !!on?.quote, () => editor?.chain().focus().toggleBlockquote().run(), <Quote className="size-4" />)}
        {tool('Link', !!on?.link, setLink, <Link2 className="size-4" />)}
        {tool('Table', false, () => editor?.chain().focus().insertTable({ rows: 3, cols: 3, withHeaderRow: true }).run(), <TableIcon className="size-4" />)}
        {tool('Insert image', false, () => picker.current?.click(), busy ? <Loader2 className="size-4 animate-spin" /> : <ImagePlus className="size-4" />)}
        {tool('Undo', false, () => editor?.chain().focus().undo().run(), <Undo2 className="size-4" />)}
        {tool('Redo', false, () => editor?.chain().focus().redo().run(), <Redo2 className="size-4" />)}
        <input
          ref={picker} type="file" multiple accept="image/png,image/jpeg,image/webp,image/gif" className="sr-only" tabIndex={-1}
          aria-label={`Upload image into ${label}`}
          onChange={(e) => { const list = imageFiles(e.target.files); e.target.value = ''; if (list.length) void insertFiles(list); }}
        />
      </div>
      <EditorContent editor={editor} />
      <p className={`border-t px-3 py-1.5 text-right text-xs ${words > RICH_TEXT_MAX_WORDS ? 'text-destructive font-medium' : 'text-muted-foreground'}`} aria-live="polite">
        {words.toLocaleString('en-GB')} / {RICH_TEXT_MAX_WORDS.toLocaleString('en-GB')} words{words > RICH_TEXT_MAX_WORDS ? ' — over the limit; shorten before saving' : ''}
      </p>
      {busy ? <p className="text-muted-foreground border-t px-3 py-2 text-xs" role="status">Adding image…</p> : null}
    </div>
  );
}
