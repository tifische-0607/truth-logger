import { useState } from "react";

import { AreaIn, csvList, Submit, TextIn, useDbAction } from "@/components/engagement/ui";
import { Button } from "@/components/ui/button";
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from "@/components/ui/dialog";
import { supabase } from "@/integrations/supabase/client";
import type { Candidate, Workspace } from "@/lib/projects";

/**
 * Revise the screening details already recorded on an engagement item: the score,
 * the terms that matched, where it came from and the note. The evidence itself is
 * never edited here — the captured text, files and hashes stay as they were.
 */
export function ItemDetailsDialog({
  ws,
  cand,
  open,
  onOpenChange,
}: {
  ws: Workspace;
  cand: Candidate;
  open: boolean;
  onOpenChange: (v: boolean) => void;
}) {
  const [score, setScore] = useState(cand.score == null ? "" : String(cand.score));
  const [terms, setTerms] = useState(cand.matchedTerms.join(", "));
  const [line, setLine] = useState(cand.sourceLine ?? "");
  const [chunk, setChunk] = useState(cand.chunkNo == null ? "" : String(cand.chunkNo));
  const [note, setNote] = useState(cand.note ?? "");
  const save = useDbAction(
    ws,
    async () => {
      if (score.trim() && Number.isNaN(Number(score))) throw new Error("The score must be a number");
      if (chunk.trim() && Number.isNaN(Number(chunk)))
        throw new Error("The chunk number must be a number");
      const { error } = await supabase
        .from("project_items")
        .update({
          screen_score: score.trim() ? Number(score) : null,
          matched_terms: csvList(terms),
          source_line: line.trim() || null,
          chunk_no: chunk.trim() ? Number(chunk) : null,
          note: note.trim() || null,
        })
        .eq("id", cand.id);
      if (error) throw error;
    },
    "Item details saved",
    () => onOpenChange(false),
  );

  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent>
        <DialogHeader>
          <DialogTitle>Edit item details · {cand.code}</DialogTitle>
          <DialogDescription>
            Only how this item was screened is changed here. The captured text, files and hashes
            stay exactly as they were recorded.
          </DialogDescription>
        </DialogHeader>
        <div className="grid gap-4 sm:grid-cols-2">
          <TextIn label="Screening score" value={score} onChange={setScore} type="number" />
          <TextIn label="Chunk number" value={chunk} onChange={setChunk} type="number" />
          <TextIn
            label="Matched terms (comma separated)"
            value={terms}
            onChange={setTerms}
            className="sm:col-span-2"
          />
          <TextIn label="Source line" value={line} onChange={setLine} className="sm:col-span-2" />
          <AreaIn
            label="Note"
            value={note}
            onChange={setNote}
            className="sm:col-span-2"
            hint="Why this item was screened in, or what was corrected."
          />
        </div>
        <DialogFooter>
          <Button variant="outline" onClick={() => onOpenChange(false)}>
            Cancel
          </Button>
          <Submit pending={save.isPending} onClick={() => save.mutate()}>
            Save details
          </Submit>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}

/** Revise the note on a case folder already linked to the engagement. */
export function CaseNoteDialog({
  ws,
  cs,
  open,
  onOpenChange,
}: {
  ws: Workspace;
  cs: Workspace["cases"][number];
  open: boolean;
  onOpenChange: (v: boolean) => void;
}) {
  const [note, setNote] = useState(cs.note ?? "");
  const save = useDbAction(
    ws,
    async () => {
      const { error } = await supabase
        .from("project_cases")
        .update({ note: note.trim() || null })
        .eq("project_id", ws.project.id)
        .eq("case_id", cs.case_id);
      if (error) throw error;
    },
    "Case note saved",
    () => onOpenChange(false),
  );

  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent>
        <DialogHeader>
          <DialogTitle>Edit case note · CASE-{cs.case_id}</DialogTitle>
          <DialogDescription>
            The note explains why this case folder is in scope. The case itself and its evidence
            are not changed here.
          </DialogDescription>
        </DialogHeader>
        <AreaIn label="Note" value={note} onChange={setNote} rows={4} />
        <DialogFooter>
          <Button variant="outline" onClick={() => onOpenChange(false)}>
            Cancel
          </Button>
          <Submit pending={save.isPending} onClick={() => save.mutate()}>
            Save note
          </Submit>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}
