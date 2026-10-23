import { HttpClient } from "./http-client";

export { HttpClient, type HttpClientConfig, type RequestOptions } from "./http-client";
export {
  BadRequestError,
  ConflictError,
  ForbiddenError,
  HttpError,
  NotFoundError,
  UnauthorizedError,
} from "./http-error";

export const httpClient = new HttpClient({
  baseUrl: process.env.NEXT_PUBLIC_API_URL ?? "http://localhost:3000",
});
