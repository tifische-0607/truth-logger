import { describe, expect, it } from 'vitest';
import { clientClassificationSchema } from './client-classification';

describe('client classification', () => {
  it.each(['Clients', 'Civil partners', 'Academic partners', 'Others', 'None'])('accepts %s', value => {
    expect(clientClassificationSchema.parse(value)).toBe(value);
  });
  it('rejects classifications outside the requested options', () => {
    expect(clientClassificationSchema.safeParse('Sponsor').success).toBe(false);
  });
});