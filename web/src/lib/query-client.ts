import {
  MutationCache,
  QueryClient,
  defaultShouldDehydrateQuery,
  isServer,
  type QueryKey,
} from "@tanstack/react-query";
import { HttpError } from "@/lib/http";

declare module "@tanstack/react-query" {
  interface Register {
    mutationMeta: {
      // Query keys to invalidate after the mutation succeeds.
      invalidates?: QueryKey[];
    };
  }
}

function makeQueryClient() {
  const queryClient: QueryClient = new QueryClient({
    mutationCache: new MutationCache({
      // Returning the promise keeps the mutation pending until the invalidated queries have refetched.
      onSuccess: (_data, _variables, _context, mutation) =>
        Promise.all(
          (mutation.meta?.invalidates ?? []).map((queryKey) =>
            queryClient.invalidateQueries({ queryKey }),
          ),
        ),
    }),
    defaultOptions: {
      queries: {
        // With SSR, set a staleTime above 0 to avoid refetching immediately on the client.
        staleTime: 60 * 1000,
        // Retrying a 4xx won't help; retry other failures up to 3 times.
        retry: (count, error) =>
          !(error instanceof HttpError && error.isClientError) && count < 3,
      },
      dehydrate: {
        // Also dehydrate pending queries so server components can stream prefetched data.
        shouldDehydrateQuery: (query) =>
          defaultShouldDehydrateQuery(query) ||
          query.state.status === "pending",
      },
    },
  });

  return queryClient;
}

let browserQueryClient: QueryClient | undefined;

export function getQueryClient() {
  // Server: always make a new client so data is never shared between requests.
  if (isServer) return makeQueryClient();
  // Browser: reuse one client so React suspending during the initial render doesn't recreate it.
  browserQueryClient ??= makeQueryClient();
  return browserQueryClient;
}
