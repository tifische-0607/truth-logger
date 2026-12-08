import { z } from 'zod';

/** Stages ahead of numbered phase 0. The numbered phases, gates and clocks apply only at Brief. */
export const PROJECT_STAGES = [
  { id: 'concept', name: 'Concept', blurb: 'Develop the key ideas and opportunities we hope to propose to the potential client.' },
  { id: 'proposal', name: 'Proposal', blurb: 'Present the proposed idea to the potential client for formal engagement.' },
  { id: 'brief', name: 'Brief', blurb: 'The engagement is agreed: open the engagement file and work towards the signed brief (G0).' },
] as const;
export type ProjectStage = (typeof PROJECT_STAGES)[number]['id'];
export const NEW_PROJECT_STAGE: ProjectStage = 'concept';
export const projectStageSchema = z.enum(['concept', 'proposal', 'brief']);

export function stageOf(value: string | null | undefined): ProjectStage {
  const parsed = projectStageSchema.safeParse(value);
  return parsed.success ? parsed.data : 'brief';
}
export function stageName(value: string | null | undefined): string {
  const id = stageOf(value);
  return PROJECT_STAGES.find(s => s.id === id)?.name ?? 'Brief';
}
/** The stage before and after, in the order Concept > Proposal > Brief. */
export function stageNeighbours(value: string | null | undefined): { previous: ProjectStage | null; next: ProjectStage | null } {
  const i = PROJECT_STAGES.findIndex(s => s.id === stageOf(value));
  return { previous: PROJECT_STAGES[i - 1]?.id ?? null, next: PROJECT_STAGES[i + 1]?.id ?? null };
}
