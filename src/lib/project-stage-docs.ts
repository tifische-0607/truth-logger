import { z } from 'zod';

import { RICH_TEXT_MAX_CHARS, RICH_TEXT_MAX_WORDS, countRichTextWords, normaliseRichText } from './rich-text';

/** Stages that carry their own documentation ahead of the Brief. */
export const DOCUMENTED_STAGES = ['concept', 'proposal'] as const;
export type DocumentedStage = (typeof DOCUMENTED_STAGES)[number];

export const STAGE_FILE_BUCKET = 'project-stage-files';
export const CONCEPT_MOCKUP_DESCRIPTION = 'concept_mockup';
export const MOCKUP_IMAGE_TYPES = ['image/png', 'image/jpeg', 'image/webp', 'image/gif'] as const;

export function mockupFileProblem(file: { size: number; type: string }): string | null {
  return stageFileProblem(file) ?? (MOCKUP_IMAGE_TYPES.some((type) => type === file.type) ? null : 'Choose a PNG, JPEG, WebP or GIF screenshot.');
}
/** Matches the bucket's size limit. */
export const STAGE_FILE_MAX_BYTES = 50 * 1024 * 1024;

export const STAGE_DOC_FIELDS: Record<DocumentedStage, { title: string; summary: string; detail: string; notes: string }> = {
  concept: { title: 'Concept', summary: 'Key ideas', detail: 'Opportunities', notes: 'Notes' },
  proposal: { title: 'Proposal', summary: 'Proposed idea', detail: 'Presented to and when', notes: 'Client response and notes' },
};

/** Each field holds sanitised rich text; an editor left empty is stored as an empty field. */
const richField = z.string().transform(normaliseRichText).pipe(
  z.string()
    .max(RICH_TEXT_MAX_CHARS, 'This field is too long. Shorten it or move detail into an attached file.')
    .refine((html) => countRichTextWords(html) <= RICH_TEXT_MAX_WORDS, 'Each field takes up to 3,000 words. Shorten it or move detail into an attached file.'),
);
export const stageNotesSchema = z.object({
  summary: richField,
  detail: richField,
  challenges_issues: richField.default(''),
  notes: richField,
});
export type StageNotes = z.infer<typeof stageNotesSchema>;

/** Stages whose documentation is shown: every documented stage up to the project's current one. */
export function documentedStagesFor(stage: string | null | undefined): DocumentedStage[] {
  return stage === 'concept' ? ['concept'] : ['concept', 'proposal'];
}

export function safeFileName(name: string): string {
  const cleaned = name.replace(/[^\w.-]+/g, '_').replace(/^[_.]+/, '').slice(0, 180);
  return cleaned || 'file';
}

/** Immutable, hash-qualified location; the database refuses any path that does not match the record. */
export function stageFilePath(projectId: string, stage: DocumentedStage, sha256: string, fileName: string): string {
  return `projects/${projectId}/${stage}/${sha256}/${safeFileName(fileName)}`;
}

export function stageFileProblem(file: { size: number }): string | null {
  if (file.size <= 0) return 'This file is empty.';
  if (file.size > STAGE_FILE_MAX_BYTES) return 'This file is larger than 50 MB.';
  return null;
}
