/**
 * Who is calling. The `api` function checks the caller's JWT with Supabase Auth
 * (auth.getUser) and builds this context; handlers then call requireRole.
 * The role lives in app_metadata, which only the service-role key can change,
 * so a client can't promote itself.
 */
import { ApiError } from '../errors.ts';
import { Role } from '../types.ts';

export interface Ctx {
  uid: string;
  role: Role | null;
  /** Phone-login accounts have an email derived from the phone number (see phoneAccount.ts). */
  email: string | null;
}

/** Throws unless the caller has one of the roles. Returns the caller's uid. */
export function requireRole(ctx: Ctx, ...roles: Role[]): string {
  if (!ctx.role || !roles.includes(ctx.role)) {
    throw new ApiError('permission-denied', 'Your account is not allowed to do this.');
  }
  return ctx.uid;
}
