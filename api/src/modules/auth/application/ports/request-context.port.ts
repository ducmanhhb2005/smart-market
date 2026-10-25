export interface RequestContext {
  ipAddress: string | null;
  userAgent: string | null;
}

export const REQUEST_CONTEXT = Symbol('REQUEST_CONTEXT');
