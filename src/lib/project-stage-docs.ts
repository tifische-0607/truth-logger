import { z } from 'zod';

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

export const stageNotesSchema = z.object({
  summary: z.string().trim().max(20000),
  detail: z.string().trim().max(20000),
  challenges_issues: z.string().trim().max(20000).default(''),
  notes: z.string().trim().max(20000),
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
