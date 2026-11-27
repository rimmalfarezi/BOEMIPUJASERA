import {z} from 'zod';
export const lineSchema=z.object({item_id:z.string().uuid(),quantity:z.number().int().min(1).max(50),modifiers:z.array(z.string().uuid()).max(30),note:z.string().max(300)});
export const checkoutSchema=z.object({session:z.string().uuid().nullable(),key:z.string().uuid(),name:z.string().trim().min(1).max(80),lines:z.array(lineSchema).min(1).max(50),posOutlet:z.string().uuid().nullable().optional(),tableLabel:z.string().max(40).optional(),paymentMethod:z.enum(['cash','qris']).optional()});
export type Line=z.infer<typeof lineSchema>;
