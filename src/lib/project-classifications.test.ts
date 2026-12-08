import { describe, expect, it } from 'vitest';
import { projectClassificationsSchema } from './project-classifications';

describe('project classifications', () => {
  it.each(['Misinformation', 'Disinformation', 'Hate', 'To Be Determined', 'None'])('accepts %s', value => {
    expect(projectClassificationsSchema.parse([value])).toEqual([value]);
  });
  it('keeps multiple classifications on one project', () => {
    expect(projectClassificationsSchema.parse(['Misinformation', 'Disinformation', 'Hate'])).toEqual(['Misinformation', 'Disinformation', 'Hate']);
  });
  it('requires at least one selection', () => {
    expect(projectClassificationsSchema.safeParse([]).success).toBe(false);
  });
  it('rejects classifications outside the five requested options', () => {
    expect(projectClassificationsSchema.safeParse(['Spam']).success).toBe(false);
  });
});