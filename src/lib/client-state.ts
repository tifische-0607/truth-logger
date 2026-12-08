import { z } from 'zod';

export const CLIENT_STATES = ['Lead', 'Prospect', 'Engaged', 'Secured', 'Lost', 'Deferred'] as const;
export const clientStateSchema = z.enum(CLIENT_STATES);
