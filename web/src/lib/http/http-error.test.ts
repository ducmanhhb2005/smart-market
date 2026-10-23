import { describe, expect, it } from "vitest";
import {
  BadRequestError,
  ConflictError,
  ForbiddenError,
  HttpError,
  NotFoundError,
  UnauthorizedError,
  createHttpError,
} from "./http-error";

describe("createHttpError", () => {
  it.each([
    [400, BadRequestError],
    [401, UnauthorizedError],
    [403, ForbiddenError],
    [404, NotFoundError],
    [409, ConflictError],
  ])("maps %i to its subclass", (status, ErrorClass) => {
    const error = createHttpError(status, "message", { detail: 1 });

    expect(error).toBeInstanceOf(ErrorClass);
    expect(error).toBeInstanceOf(HttpError);
    expect(error.status).toBe(status);
    expect(error.message).toBe("message");
    expect(error.body).toEqual({ detail: 1 });
  });

  it("falls back to HttpError for other statuses", () => {
    const error = createHttpError(500, "Internal server error");

    expect(error.constructor).toBe(HttpError);
    expect(error.isServerError).toBe(true);
    expect(error.isClientError).toBe(false);
  });
});

describe("HttpError subclasses", () => {
  it("can be thrown with only a default message", () => {
    const error = new NotFoundError();

    expect(error.status).toBe(404);
    expect(error.message).toBe("Not found");
    expect(error.name).toBe("NotFoundError");
    expect(error.isClientError).toBe(true);
  });
});
