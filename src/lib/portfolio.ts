import { stageOf } from './project-stage';

/** Open = still being worked on. Delivered and closed projects are finished and stay off the dashboard. */
export const OPEN_PROJECT_STATUSES = ['scoping', 'active', 'paused'] as const;
export function isOpenProject(status: string | null | undefined): boolean {
  return (OPEN_PROJECT_STATUSES as readonly string[]).includes(status ?? '');
}

/** Where a project stands: Concept or Proposal ahead of the numbered phases, else its phase number (null while unknown). */
export type PortfolioPosition = 'concept' | 'proposal' | number | null;
export function positionOf(stage: string | null | undefined, phase: number | null | undefined): PortfolioPosition {
  const s = stageOf(stage);
  if (s !== 'brief') return s;
  return typeof phase === 'number' && Number.isInteger(phase) && phase >= 0 && phase <= 10 ? phase : null;
}

/** Column keys in pipeline order: Concept, Proposal, then phases 0 to 10. */
export const PIPELINE_KEYS: Exclude<PortfolioPosition, null>[] = ['concept', 'proposal', 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10];

export function countByPosition(positions: PortfolioPosition[]): Map<Exclude<PortfolioPosition, null>, number> {
  const counts = new Map<Exclude<PortfolioPosition, null>, number>(PIPELINE_KEYS.map(k => [k, 0]));
  for (const p of positions) if (p !== null) counts.set(p, (counts.get(p) ?? 0) + 1);
  return counts;
}
