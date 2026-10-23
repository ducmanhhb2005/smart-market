import { QueryClient, QueryObserver } from "@tanstack/react-query";
import { describe, expect, it, vi } from "vitest";
import { HttpError, NotFoundError } from "@/lib/http";
import { getQueryClient } from "./query-client";

function retry(queryClient: QueryClient, failureCount: number, error: Error) {
  const option = queryClient.getDefaultOptions().queries?.retry;
  if (typeof option !== "function") throw new Error("retry is not a function");
  return option(failureCount, error);
}

describe("getQueryClient", () => {
  it("returns the same client in the browser", () => {
    expect(getQueryClient()).toBe(getQueryClient());
  });

  it("doesn't retry 4xx errors and retries other errors up to 3 times", () => {
    const queryClient = getQueryClient();

    expect(retry(queryClient, 0, new NotFoundError())).toBe(false);
    expect(retry(queryClient, 0, new HttpError(500, "Server error"))).toBe(true);
    expect(retry(queryClient, 2, new TypeError("fetch failed"))).toBe(true);
    expect(retry(queryClient, 3, new HttpError(500, "Server error"))).toBe(false);
  });

  it("invalidates the query keys in meta.invalidates after a mutation succeeds", async () => {
    const queryClient = getQueryClient();
    const products = vi.fn().mockResolvedValue([]);
    const users = vi.fn().mockResolvedValue([]);
    // Invalidation only refetches queries that a component (here an observer) is using.
    const unsubscribe = [
      new QueryObserver(queryClient, { queryKey: ["products", "list"], queryFn: products }),
      new QueryObserver(queryClient, { queryKey: ["users"], queryFn: users }),
    ].map((observer) => observer.subscribe(() => {}));
    await vi.waitFor(() => expect(users).toHaveBeenCalledTimes(1));
    await vi.waitFor(() => expect(products).toHaveBeenCalledTimes(1));

    await queryClient
      .getMutationCache()
      .build(queryClient, { mutationFn: async () => "ok", meta: { invalidates: [["products"]] } })
      .execute(undefined);

    expect(products).toHaveBeenCalledTimes(2);
    expect(users).toHaveBeenCalledTimes(1);
    unsubscribe.forEach((fn) => fn());
  });
});
