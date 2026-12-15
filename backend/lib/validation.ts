import { z } from 'zod';
export const scanCodeSchema = z.string().max(32).transform(v => v.trim().toUpperCase()).pipe(z.string().regex(/^MUSEUM-[0-9]{3}$/));
export const collectionIdSchema = z.uuid();
