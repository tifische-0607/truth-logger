import { z } from 'zod';

export const CLIENT_CLASSIFICATIONS = ['Clients', 'Civil partners', 'Academic partners', 'Others', 'None'] as const;
export const clientClassificationSchema = z.enum(CLIENT_CLASSIFICATIONS);