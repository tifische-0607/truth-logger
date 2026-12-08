import { describe, expect, it } from 'vitest';

import { documentedStagesFor, stageFilePath, stageFileProblem, stageNotesSchema } from './project-stage-docs';

describe('stage documentation', () => {
  it('shows only Concept while the project is at Concept', () => {
    expect(documentedStagesFor('concept')).toEqual(['concept']);
  });
  it('shows Concept and Proposal from Proposal onwards', () => {
    expect(documentedStagesFor('proposal')).toEqual(['concept', 'proposal']);
    expect(documentedStagesFor('brief')).toEqual(['concept', 'proposal']);
  });
  it('stores each file under its project, stage and SHA-256', () => {
    const sha = 'a'.repeat(64);
    expect(stageFilePath('p1', 'proposal', sha, 'Client deck (v2).pdf')).toBe(`projects/p1/proposal/${sha}/Client_deck_v2_.pdf`);
  });
  it('refuses empty files and files over 50 MB', () => {
    expect(stageFileProblem({ size: 0 })).toBe('This file is empty.');
    expect(stageFileProblem({ size: 50 * 1024 * 1024 + 1 })).toBe('This file is larger than 50 MB.');
    expect(stageFileProblem({ size: 50 * 1024 * 1024 })).toBeNull();
  });
  it('accepts blank notes so a stage can be saved part-filled', () => {
    expect(stageNotesSchema.parse({ summary: ' Idea ', detail: '', notes: '' })).toEqual({ summary: 'Idea', detail: '', notes: '' });
  });
});
