import {
  QueryClient,
  defaultShouldDehydrateQuery,
  isServer,
} from "@tanstack/react-query";

function makeQueryClient() {
  return new QueryClient({
    defaultOptions: {
      queries: {
        // With SSR, set a staleTime above 0 to avoid refetching immediately on the client.
        staleTime: 60 * 1000,
      },
      dehydrate: {
        // Also dehydrate pending queries so server components can stream prefetched data.
        shouldDehydrateQuery: (query) =>
          defaultShouldDehydrateQuery(query) ||
          query.state.status === "pending",
      },
    },
  });
}

let browserQueryClient: QueryClient | undefined;

export function getQueryClient() {
  // Server: always make a new client so data is never shared between requests.
  if (isServer) return makeQueryClient();
  // Browser: reuse one client so React suspending during the initial render doesn't recreate it.
  browserQueryClient ??= makeQueryClient();
  return browserQueryClient;
}
