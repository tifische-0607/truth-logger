import { describe, expect, it } from 'vitest';
import { CLIENT_STATES, clientStateSchema } from './client-state';

describe('client state', () => {
  it('offers exactly the six states in order', () => {
    expect([...CLIENT_STATES]).toEqual(['Lead', 'Prospect', 'Engaged', 'Secured', 'Lost', 'Deferred']);
  });
  it.each(['Lead', 'Prospect', 'Engaged', 'Secured', 'Lost', 'Deferred'])('accepts %s', value => {
    expect(clientStateSchema.parse(value)).toBe(value);
  });
  it('rejects states outside the six', () => {
    expect(clientStateSchema.safeParse('Won').success).toBe(false);
  });
});
