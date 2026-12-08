import { describe, expect, it } from 'vitest';
import { countByPosition, isOpenProject, positionOf } from './portfolio';

describe('portfolio dashboard', () => {
  it('counts scoping, active and paused projects as open, not delivered or closed', () => {
    expect(['scoping', 'active', 'paused'].map(isOpenProject)).toEqual([true, true, true]);
    expect(['delivered', 'closed', '', null].map(isOpenProject)).toEqual([false, false, false, false]);
  });
  it('places Concept and Proposal ahead of the numbered phases', () => {
    expect(positionOf('concept', 4)).toBe('concept');
    expect(positionOf('proposal', null)).toBe('proposal');
    expect(positionOf('brief', 0)).toBe(0);
    expect(positionOf('brief', 7)).toBe(7);
  });
  it('leaves the phase unknown rather than guessing', () => {
    expect(positionOf('brief', null)).toBeNull();
    expect(positionOf('brief', 11)).toBeNull();
  });
  it('totals projects per stage and phase', () => {
    const counts = countByPosition(['concept', 'concept', 'proposal', 0, 4, 4, null]);
    expect(counts.get('concept')).toBe(2);
    expect(counts.get('proposal')).toBe(1);
    expect(counts.get(0)).toBe(1);
    expect(counts.get(4)).toBe(2);
    expect(counts.get(9)).toBe(0);
  });
});
