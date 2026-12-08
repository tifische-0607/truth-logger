import { z } from 'zod';

export const PROJECT_CLASSIFICATIONS = ['Misinformation', 'Disinformation', 'Hate', 'To Be Determined', 'None'] as const;
export type ProjectClassification = (typeof PROJECT_CLASSIFICATIONS)[number];
export const projectClassificationsSchema = z.array(z.enum(PROJECT_CLASSIFICATIONS))
  .min(1, 'Select at least one classification.')
  .max(5)
  .transform(values => PROJECT_CLASSIFICATIONS.filter(value => values.includes(value)));