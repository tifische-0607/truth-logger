import { describe, expect, it } from 'vitest';
import { NEW_PROJECT_STAGE, PROJECT_STAGES, projectStageSchema, stageNeighbours, stageOf } from './project-stage';

describe('project stages', () => {
  it('runs Concept > Proposal > Brief', () => {
    expect(PROJECT_STAGES.map(s => s.name)).toEqual(['Concept', 'Proposal', 'Brief']);
  });
  it('starts new projects at Concept', () => {
    expect(NEW_PROJECT_STAGE).toBe('concept');
  });
  it('moves Concept on to Proposal and Proposal on to Brief', () => {
    expect(stageNeighbours('concept')).toEqual({ previous: null, next: 'proposal' });
    expect(stageNeighbours('proposal')).toEqual({ previous: 'concept', next: 'brief' });
    expect(stageNeighbours('brief')).toEqual({ previous: 'proposal', next: null });
  });
  it('treats a project without a stage as already at Brief', () => {
    expect(stageOf(null)).toBe('brief');
  });
  it('rejects stages outside the three', () => {
    expect(projectStageSchema.safeParse('pitch').success).toBe(false);
  });
});
