import { createHttpError } from "./http-error";

type QueryParams = Record<string, string | number | boolean | undefined>;

export type RequestOptions = Omit<RequestInit, "method" | "body"> & {
  params?: QueryParams;
};

export type HttpClientConfig = {
  baseUrl: string;
  headers?: HeadersInit;
};

export class HttpClient {
  constructor(private readonly config: HttpClientConfig) {}

  get<TResponse>(path: string, options?: RequestOptions) {
    return this.request<TResponse>("GET", path, undefined, options);
  }

  post<TResponse, TRequest = undefined>(
    path: string,
    body?: TRequest,
    options?: RequestOptions,
  ) {
    return this.request<TResponse>("POST", path, body, options);
  }

  put<TResponse, TRequest = undefined>(
    path: string,
    body?: TRequest,
    options?: RequestOptions,
  ) {
    return this.request<TResponse>("PUT", path, body, options);
  }

  patch<TResponse, TRequest = undefined>(
    path: string,
    body?: TRequest,
    options?: RequestOptions,
  ) {
    return this.request<TResponse>("PATCH", path, body, options);
  }

  delete<TResponse>(path: string, options?: RequestOptions) {
    return this.request<TResponse>("DELETE", path, undefined, options);
  }

  private async request<TResponse>(
    method: string,
    path: string,
    body: unknown,
    { params, headers, ...init }: RequestOptions = {},
  ): Promise<TResponse> {
    const response = await fetch(this.buildUrl(path, params), {
      ...init,
      method,
      headers: {
        "Content-Type": "application/json",
        ...this.config.headers,
        ...headers,
      },
      body: body === undefined ? undefined : JSON.stringify(body),
    });

    const data = await this.parseBody(response);

    if (!response.ok) {
      throw createHttpError(
        response.status,
        this.getErrorMessage(data) ?? response.statusText,
        data,
      );
    }

    return data as TResponse;
  }

  private buildUrl(path: string, params?: QueryParams) {
    const url = `${this.config.baseUrl.replace(/\/$/, "")}${path}`;
    const searchParams = new URLSearchParams();

    for (const [key, value] of Object.entries(params ?? {})) {
      if (value !== undefined) searchParams.set(key, String(value));
    }

    const query = searchParams.toString();
    return query ? `${url}?${query}` : url;
  }

  private async parseBody(response: Response): Promise<unknown> {
    const text = await response.text();
    if (!text) return undefined;

    const isJson = response.headers
      .get("Content-Type")
      ?.includes("application/json");

    return isJson ? JSON.parse(text) : text;
  }

  // NestJS errors look like { statusCode, message, error }; validation errors send message as a list.
  private getErrorMessage(data: unknown) {
    if (typeof data !== "object" || data === null || !("message" in data)) {
      return undefined;
    }

    const { message } = data;
    return Array.isArray(message) ? message.join(", ") : String(message);
  }
}
