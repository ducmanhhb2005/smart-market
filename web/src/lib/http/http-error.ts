// Base class for every failed HTTP response. Subclasses cover the statuses callers handle specifically;
// any other status is thrown as a plain HttpError.
export class HttpError extends Error {
  constructor(
    public readonly status: number,
    message: string,
    public readonly body?: unknown,
  ) {
    super(message);
    this.name = "HttpError";
  }

  get isClientError() {
    return this.status >= 400 && this.status < 500;
  }

  get isServerError() {
    return this.status >= 500;
  }
}

export class BadRequestError extends HttpError {
  constructor(message = "Bad request", body?: unknown) {
    super(400, message, body);
    this.name = "BadRequestError";
  }
}

export class UnauthorizedError extends HttpError {
  constructor(message = "Unauthorized", body?: unknown) {
    super(401, message, body);
    this.name = "UnauthorizedError";
  }
}

export class ForbiddenError extends HttpError {
  constructor(message = "Forbidden", body?: unknown) {
    super(403, message, body);
    this.name = "ForbiddenError";
  }
}

export class NotFoundError extends HttpError {
  constructor(message = "Not found", body?: unknown) {
    super(404, message, body);
    this.name = "NotFoundError";
  }
}

export class ConflictError extends HttpError {
  constructor(message = "Conflict", body?: unknown) {
    super(409, message, body);
    this.name = "ConflictError";
  }
}

export function createHttpError(status: number, message: string, body?: unknown): HttpError {
  switch (status) {
    case 400:
      return new BadRequestError(message, body);
    case 401:
      return new UnauthorizedError(message, body);
    case 403:
      return new ForbiddenError(message, body);
    case 404:
      return new NotFoundError(message, body);
    case 409:
      return new ConflictError(message, body);
    default:
      return new HttpError(status, message, body);
  }
}
