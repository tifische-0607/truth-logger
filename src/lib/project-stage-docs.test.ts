import { describe, expect, it } from 'vitest';

import { documentedStagesFor, mockupFileProblem, stageFilePath, stageFileProblem, stageNotesSchema } from './project-stage-docs';

describe('stage documentation', () => {
  it('accepts mockup screenshots but refuses non-image files', () => {
    expect(mockupFileProblem({ size: 100, type: 'image/png' })).toBeNull();
    expect(mockupFileProblem({ size: 100, type: 'application/pdf' })).toBe('Choose a PNG, JPEG, WebP or GIF screenshot.');
  });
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
    expect(stageNotesSchema.parse({ summary: ' Idea ', detail: '', notes: '' })).toEqual({ summary: 'Idea', detail: '', challenges_issues: '', notes: '' });
  });
  it('saves challenges and issues separately from the other Concept notes', () => {
    expect(stageNotesSchema.parse({ summary: 'Idea', detail: 'Opportunity', challenges_issues: ' Limited source access ', notes: 'Next steps' })).toEqual({ summary: 'Idea', detail: 'Opportunity', challenges_issues: 'Limited source access', notes: 'Next steps' });
  });
});
