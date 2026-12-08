import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { Download, FileText, ImagePlus, Loader2, Paperclip, Pencil, Trash2 } from "lucide-react";
import { useRef, useState } from "react";
import { toast } from "sonner";

import { supabase } from "@/integrations/supabase/client";
import { Section } from "@/components/engagement/ui";
import { MockupPreview } from "@/components/engagement/MockupPreview";
import { Button } from "@/components/ui/button";
import { Dialog, DialogContent, DialogDescription, DialogHeader, DialogTitle } from "@/components/ui/dialog";
import { Label } from "@/components/ui/label";
import { RichTextEditor, type InlineImage } from "@/components/richtext/RichTextEditor";
import { RichTextView } from "@/components/richtext/RichTextView";
import { sanitizeRichText } from "@/components/richtext/stage-image";
import { INLINE_IMAGE_DESCRIPTION, isRichTextEmpty } from "@/lib/rich-text";
import { sha256Hex } from "@/lib/engagement-outputs";
import { formatBytes, formatDateTime } from "@/lib/format";
import { errorMessage } from "@/lib/portal-access";
import {
  STAGE_DOC_FIELDS,
  CONCEPT_MOCKUP_DESCRIPTION,
  MOCKUP_IMAGE_TYPES,
  STAGE_FILE_BUCKET,
  documentedStagesFor,
  stageFilePath,
  stageFileProblem,
  stageNotesSchema,
  mockupFileProblem,
  type DocumentedStage,
  type StageNotes,
} from "@/lib/project-stage-docs";
import { PROJECT_STAGES, stageOf } from "@/lib/project-stage";
import type { Workspace } from "@/lib/projects";

type NoteRow = { stage: string; summary: string; detail: string; challenges_issues: string; notes: string; updated_by: string | null; updated_at: string };
type FileRow = {
  id: string; stage: string; file_name: string; storage_path: string; sha256: string; size_bytes: number;
  uploaded_by: string | null; uploaded_at: string; removed_at: string | null; description: string;
};

const EDIT_ROLES = ["owner", "engagement_lead", "lead_analyst", "analyst", "collection_operator", "evidence_officer", "data_steward", "management"];

/** Editable Concept and Proposal documentation with attached files. The database decides who may save. */
export function StageRecords({ ws }: { ws: Workspace }) {
  const projectId = ws.project.id;
  const key = ["stage-docs", projectId];
  const docs = useQuery({
    queryKey: key,
    queryFn: async () => {
      const [notes, files] = await Promise.all([
        supabase.from("project_stage_notes").select("stage,summary,detail,challenges_issues,notes,updated_by,updated_at").eq("project_id", projectId),
        supabase.from("project_stage_files").select("id,stage,file_name,storage_path,sha256,size_bytes,uploaded_by,uploaded_at,removed_at,description").eq("project_id", projectId).order("uploaded_at"),
      ]);
      if (notes.error) throw notes.error;
      if (files.error) throw files.error;
      return { notes: notes.data as NoteRow[], files: files.data as FileRow[] };
    },
  });
  const canEdit = ws.has(...EDIT_ROLES) || ws.role === "management";
  const stages = documentedStagesFor(stageOf(ws.project.stage));
  return (
    <>
      {docs.error ? <p role="alert" className="bg-failed text-failed-foreground rounded-md p-3 text-sm">{errorMessage(docs.error)}</p> : null}
      {stages.map((stage) => (
        <StageRecord
          key={stage}
          projectId={projectId}
          stage={stage}
          loading={docs.isPending}
          note={docs.data?.notes.find((n) => n.stage === stage) ?? null}
          files={(docs.data?.files ?? []).filter((f) => f.stage === stage)}
          canEdit={canEdit}
          queryKey={key}
        />
      ))}
    </>
  );
}

function StageRecord({ projectId, stage, note, files, canEdit, loading, queryKey }: {
  projectId: string; stage: DocumentedStage; note: NoteRow | null; files: FileRow[]; canEdit: boolean; loading: boolean; queryKey: string[];
}) {
  const qc = useQueryClient();
  const labels = STAGE_DOC_FIELDS[stage];
  const blurb = PROJECT_STAGES.find((s) => s.id === stage)?.blurb;
  const [editing, setEditing] = useState(false);
  const [form, setForm] = useState<StageNotes>({ summary: "", detail: "", challenges_issues: "", notes: "" });
  const fileInput = useRef<HTMLInputElement>(null);
  const mockupInput = useRef<HTMLInputElement>(null);
  const [viewing, setViewing] = useState<string | null>(null);
  const refresh = () => qc.invalidateQueries({ queryKey });

  const save = useMutation({
    mutationFn: async () => {
      const checked = stageNotesSchema.safeParse({
        summary: sanitizeRichText(form.summary), detail: sanitizeRichText(form.detail),
        challenges_issues: sanitizeRichText(form.challenges_issues), notes: sanitizeRichText(form.notes),
      });
      if (!checked.success) {
        const issue = checked.error.issues[0];
        const field = fields.find((f) => f.id === issue?.path[0]);
        throw new Error(`${field ? `${field.label}: ` : ''}${issue?.message ?? 'These notes could not be saved.'}`);
      }
      const values = checked.data;
      const { error } = await supabase.from("project_stage_notes").upsert({ project_id: projectId, stage, ...values }, { onConflict: "project_id,stage" });
      if (error) throw error;
    },
    onSuccess: async () => { await refresh(); setEditing(false); toast.success(`${labels.title} saved`); },
  });

  const attach = useMutation({
    mutationFn: async ({ list, mockup = false }: { list: File[]; mockup?: boolean }) => {
      let added = 0;
      for (const file of list) {
        const problem = mockup ? mockupFileProblem(file) : stageFileProblem(file);
        if (problem) throw new Error(`${file.name}: ${problem}`);
        const sha = await sha256Hex(await file.arrayBuffer());
        if (files.some((f) => f.sha256 === sha && !f.removed_at)) throw new Error(`${file.name}: this exact file is already attached to ${labels.title}.`);
        const path = stageFilePath(projectId, stage, sha, file.name);
        const up = await supabase.storage.from(STAGE_FILE_BUCKET).upload(path, file, { upsert: false, contentType: file.type || "application/octet-stream" });
        if (up.error && !/exists/i.test(up.error.message)) throw new Error(`${file.name}: ${up.error.message}`);
        const { error } = await supabase.from("project_stage_files").insert({
          project_id: projectId, stage, file_name: file.name.slice(0, 255), storage_path: path, sha256: sha, size_bytes: file.size, mime_type: file.type || null,
          description: mockup ? CONCEPT_MOCKUP_DESCRIPTION : "",
        });
        if (error) throw new Error(`${file.name}: ${error.code === "23505" ? "this exact file was attached here before; it cannot be attached again under the same name." : error.message}`);
        added += 1;
      }
      return added;
    },
    onSuccess: (n) => toast.success(n === 1 ? "File attached" : `${n} files attached`),
    onError: (e) => toast.error(errorMessage(e), { duration: 12000 }),
    onSettled: async () => { if (fileInput.current) fileInput.current.value = ""; if (mockupInput.current) mockupInput.current.value = ""; await refresh(); },
  });

  /** Images placed inside a field are private stage files too: hash-qualified, never overwritten, reused when identical. */
  const uploadInlineImage = async (file: File): Promise<InlineImage> => {
    const problem = mockupFileProblem(file);
    if (problem) throw new Error(`${file.name}: ${problem.replace("screenshot", "image")}`);
    const sha = await sha256Hex(await file.arrayBuffer());
    const known = files.find((f) => f.sha256 === sha);
    if (known) return { path: known.storage_path, sha256: sha };
    const path = stageFilePath(projectId, stage, sha, file.name);
    const up = await supabase.storage.from(STAGE_FILE_BUCKET).upload(path, file, { upsert: false, contentType: file.type });
    if (up.error && !/exists/i.test(up.error.message)) throw new Error(`${file.name}: ${up.error.message}`);
    const { error } = await supabase.from("project_stage_files").insert({
      project_id: projectId, stage, file_name: file.name.slice(0, 255), storage_path: path, sha256: sha, size_bytes: file.size, mime_type: file.type,
      description: INLINE_IMAGE_DESCRIPTION,
    });
    if (error && error.code !== "23505") throw new Error(`${file.name}: ${error.message}`);
    void refresh();
    return { path, sha256: sha };
  };

  const remove = useMutation({
    mutationFn: async (f: FileRow) => {
      const { data, error } = await supabase.from("project_stage_files").update({ removed_at: new Date().toISOString() }).eq("id", f.id).select("id").maybeSingle();
      if (error) throw error;
      if (!data) throw new Error("You are not permitted to remove this file.");
    },
    onSuccess: async () => { await refresh(); toast.success("File marked as removed"); },
    onError: (e) => toast.error(errorMessage(e), { duration: 12000 }),
  });

  const download = async (f: FileRow) => {
    const { data, error } = await supabase.storage.from(STAGE_FILE_BUCKET).download(f.storage_path);
    if (error || !data) { toast.error(error?.message ?? "Could not open the file."); return; }
    if ((await sha256Hex(await data.arrayBuffer())) !== f.sha256) { toast.error("Blocked: this file's SHA-256 does not match the record."); return; }
    const url = URL.createObjectURL(data);
    const a = document.createElement("a"); a.href = url; a.download = f.file_name; a.click();
    URL.revokeObjectURL(url);
  };

  const startEdit = () => { setForm({ summary: note?.summary ?? "", detail: note?.detail ?? "", challenges_issues: note?.challenges_issues ?? "", notes: note?.notes ?? "" }); save.reset(); setEditing(true); };
  const fields: Array<{ id: keyof StageNotes; label: string }> = [
    { id: "summary", label: labels.summary }, { id: "detail", label: labels.detail },
    ...(stage === "concept" ? [{ id: "challenges_issues" as const, label: "Challenges & Issues" }] : []),
    { id: "notes", label: labels.notes },
  ];
  const listed = files.filter((f) => f.description !== INLINE_IMAGE_DESCRIPTION);
  const live = listed.filter((f) => !f.removed_at);
  const mockups = stage === "concept" ? live.filter((f) => f.description === CONCEPT_MOCKUP_DESCRIPTION) : [];
  const viewed = mockups.find((f) => f.id === viewing) ?? null;
  const attachments = live.filter((f) => !mockups.includes(f));
  const removed = listed.length - live.length;
  const sectionId = `stage-record-${stage}`;

  return (
    <Section
      id={sectionId}
      title={`${labels.title} documentation`}
      hint={blurb}
      actions={canEdit && !editing ? (
        <Button variant="outline" className="min-h-11" onClick={startEdit} aria-label={`Edit ${labels.title}`}>
          <Pencil className="size-4" /> Edit
        </Button>
      ) : null}
    >
      <div className="space-y-6">
        {editing ? (
          <form className="space-y-4" onSubmit={(e) => { e.preventDefault(); save.mutate(); }}>
            {fields.map((f) => (
              <div key={f.id} className="grid gap-1.5">
                <Label id={`${sectionId}-${f.id}`}>{f.label}</Label>
                <RichTextEditor label={f.label} value={form[f.id]} onChange={(html) => setForm((v) => ({ ...v, [f.id]: html }))} uploadImage={uploadInlineImage} />
              </div>
            ))}
            <p className="text-muted-foreground text-xs">Up to 3,000 words per field; each box scrolls. Paste from documents or web pages to keep headings, lists, tables, links and emphasis. Paste, drop or insert images; they are stored privately with this project.</p>
            {save.error ? <p role="alert" className="bg-failed text-failed-foreground rounded-md p-3 text-sm">{errorMessage(save.error)}</p> : null}
            <div className="flex flex-wrap gap-2">
              <Button type="submit" className="min-h-11" disabled={save.isPending}>
                {save.isPending ? <Loader2 className="size-4 animate-spin" /> : null} Save {labels.title}
              </Button>
              <Button type="button" variant="outline" className="min-h-11" disabled={save.isPending} onClick={() => setEditing(false)}>Cancel</Button>
            </div>
          </form>
        ) : (
          <dl className="grid gap-4">
            {fields.map((f) => (
              <div key={f.id}>
                <dt className="text-muted-foreground text-xs font-medium uppercase tracking-wide">{f.label}</dt>
                <dd className="mt-1 text-sm break-words">
                  {note && !isRichTextEmpty(note[f.id]) ? <RichTextView value={note[f.id]} /> : <span className="text-muted-foreground">{loading ? "Loading…" : "Not recorded yet"}</span>}
                </dd>
              </div>
            ))}
            {note ? <p className="text-muted-foreground text-xs">Last saved {formatDateTime(note.updated_at)}</p> : null}
          </dl>
        )}

        {stage === "concept" ? (
          <div className="space-y-3 border-t pt-5">
            <div className="flex flex-wrap items-center justify-between gap-3">
              <h3 className="text-sm font-semibold">Mockup screenshots ({mockups.length})</h3>
              {canEdit ? <>
                <input ref={mockupInput} type="file" multiple accept={MOCKUP_IMAGE_TYPES.join(",")} className="sr-only" aria-label="Upload mockup screenshots" onChange={(e) => { const list = Array.from(e.target.files ?? []); if (list.length) attach.mutate({ list, mockup: true }); }} />
                <Button variant="outline" className="min-h-11" disabled={attach.isPending} onClick={() => mockupInput.current?.click()}>
                  {attach.isPending ? <Loader2 className="size-4 animate-spin" /> : <ImagePlus className="size-4" />} Upload screenshots
                </Button>
              </> : null}
            </div>
            {mockups.length ? <ul className="grid grid-cols-2 gap-3 sm:grid-cols-3 lg:grid-cols-4">
              {mockups.map((f) => <li key={f.id} className="min-w-0">
                <button type="button" onClick={() => setViewing(f.id)} aria-label={`View ${f.file_name}`} className="focus-visible:ring-ring hover:border-primary block w-full overflow-hidden rounded-lg border text-left transition-colors focus-visible:ring-2 focus-visible:outline-none">
                  <MockupPreview path={f.storage_path} sha256={f.sha256} name={f.file_name} />
                  <span className="block truncate px-2 py-2 text-xs font-medium">{f.file_name}</span>
                </button>
              </li>)}
            </ul> : <p className="text-muted-foreground text-sm">No mockup screenshots attached yet.</p>}
            <Dialog open={!!viewed} onOpenChange={(open) => { if (!open) setViewing(null); }}>
              {viewed ? <DialogContent className="max-h-[95vh] overflow-y-auto sm:max-w-5xl">
                <DialogHeader>
                  <DialogTitle className="break-all pr-8">{viewed.file_name}</DialogTitle>
                  <DialogDescription>{formatBytes(viewed.size_bytes)} · uploaded {formatDateTime(viewed.uploaded_at)}</DialogDescription>
                </DialogHeader>
                <MockupPreview size="full" path={viewed.storage_path} sha256={viewed.sha256} name={viewed.file_name} />
                <div className="flex flex-wrap gap-2">
                  <Button variant="outline" className="min-h-11" onClick={() => void download(viewed)} aria-label={`Download ${viewed.file_name}`}><Download className="size-4" /> Download</Button>
                  {canEdit ? <Button variant="outline" className="min-h-11" disabled={remove.isPending} onClick={() => { remove.mutate(viewed); setViewing(null); }} aria-label={`Remove ${viewed.file_name}`}><Trash2 className="size-4" /> Remove</Button> : null}
                </div>
              </DialogContent> : null}
            </Dialog>
          </div>
        ) : null}

        <div className="space-y-3 border-t pt-5">
          <div className="flex flex-wrap items-center justify-between gap-3">
            <h3 className="text-sm font-semibold">Files ({attachments.length})</h3>
            {canEdit ? (
              <>
                <input
                  ref={fileInput}
                  type="file"
                  multiple
                  className="sr-only"
                  aria-label={`Attach files to ${labels.title}`}
                  onChange={(e) => { const list = Array.from(e.target.files ?? []); if (list.length) attach.mutate({ list }); }}
                />
                <Button variant="outline" className="min-h-11" disabled={attach.isPending} onClick={() => fileInput.current?.click()}>
                  {attach.isPending ? <Loader2 className="size-4 animate-spin" /> : <Paperclip className="size-4" />} Attach files
                </Button>
              </>
            ) : null}
          </div>
          {attachments.length ? (
            <ul className="divide-y rounded-lg border">
              {attachments.map((f) => (
                <li key={f.id} className="flex flex-wrap items-center justify-between gap-3 p-3">
                  <div className="flex min-w-0 items-start gap-3">
                    <FileText className="text-muted-foreground mt-0.5 size-5 shrink-0" aria-hidden />
                    <div className="min-w-0">
                      <p className="text-sm font-medium break-all">{f.file_name}</p>
                      <p className="text-muted-foreground text-xs">{formatBytes(f.size_bytes)} · attached {formatDateTime(f.uploaded_at)}</p>
                      <p className="text-muted-foreground font-mono text-xs break-all">SHA-256 {f.sha256}</p>
                    </div>
                  </div>
                  <div className="flex flex-wrap gap-2">
                    <Button variant="outline" className="min-h-11" onClick={() => void download(f)} aria-label={`Download ${f.file_name}`}>
                      <Download className="size-4" /> Download
                    </Button>
                    {canEdit ? (
                      <Button variant="outline" className="min-h-11" disabled={remove.isPending} onClick={() => remove.mutate(f)} aria-label={`Remove ${f.file_name}`}>
                        <Trash2 className="size-4" /> Remove
                      </Button>
                    ) : null}
                  </div>
                </li>
              ))}
            </ul>
          ) : (
            <p className="text-muted-foreground text-sm">No files attached yet.</p>
          )}
          <p className="text-muted-foreground text-xs">
            Up to 50 MB each. Files are kept privately and never overwritten{removed ? `; ${removed} removed file${removed === 1 ? " is" : "s are"} kept on record` : ""}.
          </p>
        </div>
      </div>
    </Section>
  );
}
