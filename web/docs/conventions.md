# Web conventions

Rules for all code in `web/`. Every merge request diff is reviewed against this file.

- Each rule has an ID (e.g. `HTTP-2`) so review comments can cite it.
- **MUST** rules block a merge. **SHOULD** rules are expected; deviations need a reason in the MR description or a code comment.
- When a convention changes, update this file in the same MR.

---

## 1. General (GEN)

| ID | Level | Rule |
|---|---|---|
| GEN-1 | MUST | Changes stay inside `web/`. Backend (`api/`) or mobile (`mobile/`) changes go in their own MR. |
| GEN-2 | MUST | `npm run lint`, `npm test` and `npm run build` pass. |
| GEN-3 | MUST | Next.js APIs follow the docs for the installed version (`.next-docs/`, `node_modules/next/dist/docs/`), not older versions. No deprecated APIs. |
| GEN-4 | MUST | No secrets, tokens or credentials in code. Config comes from environment variables. |
| GEN-5 | MUST | No commented-out code, `console.log`, or leftover debug code. |
| GEN-6 | SHOULD | Comments explain *why*, not *what*. Non-obvious decisions get a short comment. |
| GEN-7 | MUST | Every environment variable the app reads is listed in `.env.example` with a comment saying what it is and whether production requires it. Adding, renaming or removing one updates `.env.example` and is mentioned in the MR description, since the deployment needs it too. |

## 2. TypeScript (TS)

| ID | Level | Rule |
|---|---|---|
| TS-1 | MUST | No `any`. Use `unknown` and narrow, or a proper type. |
| TS-2 | MUST | No `@ts-ignore` / `@ts-expect-error` / `eslint-disable` without a comment explaining why. |
| TS-3 | SHOULD | Use `type` for object shapes and unions; use `interface` only when declaration merging is needed. |
| TS-4 | SHOULD | Avoid non-null assertions (`!`) and type casts (`as`) except at well-known boundaries (e.g. JSON responses in `HttpClient`). |
| TS-5 | MUST | Import from `src/` with the `@/` alias (`@/lib/http`), not long relative paths (`../../lib/http`). Relative imports are only for files in the same folder. |

## 3. Files and structure (FS)

| ID | Level | Rule |
|---|---|---|
| FS-1 | MUST | File and folder names are kebab-case (`http-client.ts`, `product-card.tsx`). |
| FS-2 | MUST | Code goes in the right place: |

```
src/
  app/                  # routes, layouts, providers (Next.js App Router only)
  components/ui/        # shadcn/ui primitives (generated, see UI-1)
  components/           # shared app components used by more than one feature
  features/<resource>/  # feature code: dto.ts, <resource>.ts (domain), <resource>-api.ts, <resource>-service.ts, components/
  lib/                  # core services reused everywhere (http, query-client, utils)
```

| ID | Level | Rule |
|---|---|---|
| FS-3 | MUST | Feature code doesn't import from another feature's folder. Shared code moves to `components/` or `lib/`. |
| FS-4 | SHOULD | A folder with a public API exposes it via `index.ts` (e.g. `@/lib/http`); import from the folder, not its internal files. |
| FS-5 | SHOULD | One main export per file (one class, one component, one hook). |

## 4. Next.js and React (NX)

| ID | Level | Rule |
|---|---|---|
| NX-1 | MUST | Components are Server Components by default. Add `"use client"` only when a component needs state, effects, event handlers or browser APIs, and keep it as low in the tree as possible. |
| NX-2 | MUST | Global providers go in `src/app/providers.tsx`, not in individual layouts or pages. |
| NX-3 | MUST | Browser-exposed env vars use the `NEXT_PUBLIC_` prefix and contain nothing secret. Server-only values never get that prefix. |
| NX-4 | MUST | Use `next/image` for images, `next/link` for internal links and `next/font` for fonts. |
| NX-5 | SHOULD | Components are function declarations with typed props (`function ProductCard({ product }: ProductCardProps)`). |

## 5. UI and styling (UI)

| ID | Level | Rule |
|---|---|---|
| UI-1 | MUST | Build UI from shadcn/ui primitives. Add new ones with `npx shadcn@latest add <name>` (run from `web/`); don't write a custom version of a primitive shadcn provides. |
| UI-2 | SHOULD | Don't hand-edit generated files in `src/components/ui/`. To change behavior, wrap them in a component outside `ui/`. If an edit is unavoidable, say so in the MR. |
| UI-3 | MUST | Style with Tailwind CSS utilities. No CSS modules, inline `style` for static styling, or new global CSS outside `globals.css`. |
| UI-4 | MUST | Use theme tokens (`bg-background`, `text-muted-foreground`, `border-border`, …). No hardcoded colors (`#fff`, `bg-[#123456]`, `text-gray-500`). New tokens go in `globals.css` for both light and dark. |
| UI-5 | MUST | Merge or conditionally apply class names with `cn()` from `@/lib/utils`, not string concatenation or template literals. |
| UI-6 | MUST | Use `lucide-react` for icons. |
| UI-7 | SHOULD | Interactive elements are accessible: real `<button>`/`<a>` elements, labels on inputs, `alt` on images, and an `aria-label` on icon-only buttons. |
| UI-8 | MUST | No `dangerouslySetInnerHTML` with data from an API, the URL or user input; render it as text. If HTML from such a source really must be rendered, sanitize it first and explain why in a comment. |

## 6. Domain logic (DOMAIN)

The backend owns the business rules and enforces them. The frontend keeps the logic the UI needs (derived values, display rules, client-side validation, formatting) in one place per resource instead of spreading it across components.

| ID | Level | Rule |
|---|---|---|
| DOMAIN-1 | MUST | Each resource's domain logic lives in `src/features/<resource>/<resource>.ts` (`product.ts`) as exported functions over the DTO types. Components and services call these functions instead of writing the logic inline (`isOutOfStock(product)`, not `product.stock === 0` in JSX). |
| DOMAIN-2 | MUST | Domain modules are pure: same input, same output, no side effects. They don't import React, TanStack Query, `next/*`, `@/lib/http`, or API and service classes. |
| DOMAIN-3 | MUST | Use plain functions over plain objects, not classes with methods. Cached data must stay plain JSON: it is dehydrated on the server and sent to the browser, and class instances lose their methods on the way. |
| DOMAIN-4 | MUST | Domain checks in the frontend are for UX only (hiding a button, validating a form before sending). Never rely on them for security; the backend checks again. |
| DOMAIN-5 | SHOULD | When a DTO's shape is awkward for the UI, add a mapper (`toProduct(dto)`) in the domain module and apply it with `select` in the service query (`select: (dtos) => dtos.map(toProduct)`). The cache keeps the raw DTO. Don't add mappers by default. |
| DOMAIN-6 | SHOULD | Domain logic used by several features goes in `src/lib/` (e.g. `lib/format.ts` for `formatPrice`), not in one feature imported by another (FS-3). |
| DOMAIN-7 | MUST | User identity and permissions never come from the browser (`localStorage`, cookies readable by JavaScript, URL params, form fields). Don't send a user ID to say whose data to load; the backend takes it from the session. |

Example domain module:

```ts
// src/features/products/product.ts
import type { ProductResponse } from "./dto";

export function isOutOfStock(product: ProductResponse) {
  return product.stock === 0;
}

export function discountedPriceCents(product: ProductResponse, percent: number) {
  return Math.round(product.priceCents * (1 - percent / 100));
}

// UX only: the backend still checks ownership on every update.
export function canEdit(product: ProductResponse, userId: string) {
  return product.ownerId === userId;
}
```

## 7. Data fetching (DATA)

| ID | Level | Rule |
|---|---|---|
| DATA-1 | MUST | Server state on the client uses TanStack Query. No `useEffect` + `useState` for fetching. |
| DATA-2 | MUST | Get the query client with `getQueryClient()` from `@/lib/query-client`. Never call `new QueryClient()` elsewhere. |
| DATA-3 | MUST | Each resource has one service class grouping all its queries and mutations: `ProductService` in `src/features/products/product-service.ts`. It receives its API class through the constructor, and the file exports a shared instance (`export const productService = new ProductService(productApi)`). Like API classes (HTTP-10), services are stateless singletons: the only fields are the injected API class and the `key`. See the example below. |
| DATA-4 | MUST | Read methods return `queryOptions()` and are named after the data (`list`, `detail`). Write methods return `mutationOptions()` and are named after the action (`create`, `update`, `remove`). Components pass them to the TanStack hooks: `useQuery(productService.list())`, `useMutation(productService.create())`. Don't write `queryKey`/`queryFn`/`mutationFn` inline in components. |
| DATA-5 | MUST | Query keys are arrays built from the service's `key` (`[...this.key, "list", params]`), so invalidating `key` refreshes every query of the resource. Every variable the `queryFn` uses is in the key. |
| DATA-6 | MUST | Write methods declare what to refresh with `meta: { invalidates: [this.key] }`; the global `MutationCache` in `@/lib/query-client` does the invalidation. Don't write `onSuccess` + `invalidateQueries` by hand. Optimistic updates (`onMutate` / `onError` with `setQueryData`) go in the service method, using the `client` from the callback context. UI reactions (navigation, toasts, resetting a form) go at the call site: `mutate(dto, { onSuccess })`. |
| DATA-7 | SHOULD | API class read methods take an optional `signal?: AbortSignal` and pass it to `HttpClient`; service queries forward theirs (`queryFn: ({ signal }) => this.api.getById(id, signal)`) so cancelled queries cancel the request. |
| DATA-8 | SHOULD | Prefetching in a Server Component: `await getQueryClient().prefetchQuery(productService.list())` + `<HydrationBoundary state={dehydrate(queryClient)}>`, after `await connection()` inside a `<Suspense>` boundary (required by `cacheComponents`). Await the prefetch: otherwise the query reaches the browser still pending and `useQuery` renders its loading state on the server. |
| DATA-9 | SHOULD | On the server, go through the service only when a client component will use the data (DATA-8). When the data stays on the server (`generateMetadata`, Server Actions, route handlers, a Server Component that only displays data), call the API class directly (`await productApi.getById(id)`): the server's `QueryClient` lives for one request, so caching there gains nothing. |

Example service class:

```ts
// src/features/products/product-service.ts
import { mutationOptions, queryOptions } from "@tanstack/react-query";
import type { CreateProductRequest, ListProductsParams, UpdateProductRequest } from "./dto";
import { ProductApi, productApi } from "./product-api";

export class ProductService {
  constructor(private readonly api: ProductApi) {}

  // Every product query key starts with this, so invalidating it refreshes them all.
  readonly key = ["products"] as const;

  list(params: ListProductsParams = {}) {
    return queryOptions({
      queryKey: [...this.key, "list", params],
      queryFn: ({ signal }) => this.api.list(params, signal),
    });
  }

  detail(id: string) {
    return queryOptions({
      queryKey: [...this.key, "detail", id],
      queryFn: ({ signal }) => this.api.getById(id, signal),
    });
  }

  create() {
    return mutationOptions({
      mutationFn: (dto: CreateProductRequest) => this.api.create(dto),
      meta: { invalidates: [this.key] },
    });
  }

  update(id: string) {
    return mutationOptions({
      mutationFn: (dto: UpdateProductRequest) => this.api.update(id, dto),
      meta: { invalidates: [this.key] },
    });
  }
}

export const productService = new ProductService(productApi);
```

Usage in a component:

```tsx
const { data, isPending, error } = useQuery(productService.list());
const createProduct = useMutation(productService.create());

createProduct.mutate(dto, { onSuccess: (product) => router.push(`/products/${product.id}`) });
```

## 8. HTTP (HTTP)

| ID | Level | Rule |
|---|---|---|
| HTTP-1 | MUST | Only API classes (HTTP-2) and `src/lib/http/` call `HttpClient`. Components and hooks go through a service class (DATA-3), which goes through an API class. No raw `fetch`, axios, or other HTTP libraries. |
| HTTP-2 | MUST | Each resource has one API class grouping all its endpoints: `ProductApi` in `src/features/products/product-api.ts`. It receives an `HttpClient` through its constructor, and the file exports a shared instance (`export const productApi = new ProductApi(httpClient)`). Other code uses the instance, never `new ProductApi()`. See the example below. |
| HTTP-3 | MUST | Each API method takes the request DTO as a typed parameter and declares the response DTO as its return type (`create(dto: CreateProductRequest): Promise<ProductResponse>`). TypeScript infers the types on the `HttpClient` call, so no `<…>` at the call site. Use `Promise<void>` for responses with no body. |
| HTTP-4 | MUST | Pass query strings as `params`, not by building URLs by hand (`get("/products", { params: { page } })`, not `` get(`/products?page=${page}`) ``). |
| HTTP-5 | MUST | `HttpClient` throws `HttpError` (`status`, `message`, `body`, `isClientError`, `isServerError`) or one of its subclasses from `@/lib/http`: `BadRequestError` (400), `UnauthorizedError` (401), `ForbiddenError` (403), `NotFoundError` (404), `ConflictError` (409). Check for a specific case with `instanceof` (`error instanceof NotFoundError`), not by comparing `status`, and throw these classes yourself instead of a plain `Error` when code needs to signal the same case. Don't parse error responses yourself. A status that callers need to handle specifically gets a new subclass in `src/lib/http/http-error.ts` and a case in `createHttpError`. |
| HTTP-6 | MUST | Cross-cutting HTTP behavior (headers, auth, error mapping) goes in `HttpClient` or its config in `src/lib/http/`, not in individual callers. |
| HTTP-7 | SHOULD | Another backend gets its own `HttpClient` instance in `src/lib/http/index.ts`, not a second client implementation. API classes for that backend receive that instance. |
| HTTP-8 | MUST | DTOs are `type`s in `src/features/<resource>/dto.ts`, named `<Action><Resource>Request` for request bodies (`CreateProductRequest`, `UpdateProductRequest`) and `<Resource>Response` for responses (`ProductResponse`). Lists use the array type (`ProductResponse[]`) unless the API wraps them. |
| HTTP-9 | SHOULD | API method names describe the action, not the HTTP verb: `list`, `getById`, `create`, `update`, `remove`. Other endpoints get a verb-first name (`publish`, `uploadImage`). |
| HTTP-10 | MUST | API classes are singletons through their exported module instance (`productApi`), not the classic pattern (no private constructor or `getInstance()`, so tests can still pass a fake `HttpClient`). Because one instance is shared by every request on the server, API classes are stateless: the only field is the injected `HttpClient`. No caches, tokens, user data or other mutable fields; per-request data (e.g. auth headers) is passed in as an argument or handled in `HttpClient` (HTTP-6). |

Example API class:

```ts
// src/features/products/product-api.ts
import { HttpClient, httpClient } from "@/lib/http";
import type { CreateProductRequest, ListProductsParams, ProductResponse, UpdateProductRequest } from "./dto";

export class ProductApi {
  constructor(private readonly http: HttpClient) {}

  list(params?: ListProductsParams, signal?: AbortSignal): Promise<ProductResponse[]> {
    return this.http.get("/products", { params, signal });
  }

  getById(id: string, signal?: AbortSignal): Promise<ProductResponse> {
    return this.http.get(`/products/${id}`, { signal });
  }

  create(dto: CreateProductRequest): Promise<ProductResponse> {
    return this.http.post("/products", dto);
  }

  update(id: string, dto: UpdateProductRequest): Promise<ProductResponse> {
    return this.http.patch(`/products/${id}`, dto);
  }

  remove(id: string): Promise<void> {
    return this.http.delete(`/products/${id}`);
  }
}

export const productApi = new ProductApi(httpClient);
```

## 9. Testing (TEST)

Tests use Vitest and Testing Library (`npm test`, `npm run test:watch`, `npm run test:coverage`).

| ID | Level | Rule |
|---|---|---|
| TEST-1 | MUST | Test files sit next to the file they test and end in `.test.ts` / `.test.tsx` (`product.ts` → `product.test.ts`). |
| TEST-2 | MUST | Domain functions (`<resource>.ts`, DOMAIN-1) have unit tests covering each rule and its edge cases. |
| TEST-3 | MUST | Code in `src/lib/` has unit tests. A change in behavior updates or adds tests in the same MR. |
| TEST-4 | MUST | A bug fix comes with a test that fails without the fix. |
| TEST-5 | SHOULD | API and service classes are tested when they do more than forward a call (optimistic updates, `select` mappers, building params). Inject a fake through the constructor instead of mocking modules. |
| TEST-6 | SHOULD | Client components with behavior (forms, validation messages, conditional rendering) have Testing Library tests that find elements by role or label, not by class names or test IDs. Async Server Components and route files aren't unit tested; Vitest doesn't support them. |
| TEST-7 | MUST | Tests never call a real backend. Mock at the boundary: `fetch` with `vi.stubGlobal` for `lib/http`, a fake API class for services. |

## 10. Git and merge requests (GIT)

| ID | Level | Rule |
|---|---|---|
| GIT-1 | MUST | Commit messages follow Conventional Commits with the `web` scope: `feat(web): …`, `fix(web): …`, `chore(web): …`, `refactor(web): …`, `test(web): …`, `docs(web): …`. |
| GIT-2 | SHOULD | One concern per commit. Setup, refactors and features go in separate commits, so the MR can be reviewed commit by commit. |
| GIT-3 | MUST | Lockfile changes only come with matching `package.json` changes. |
| GIT-4 | SHOULD | New dependencies are justified in the MR description. Prefer what's already installed. |

---

## Review configuration

Read by the `/review-mr` skill. The skill holds the scoring and verdict rules shared by every service; this section holds what is specific to `web/`.

**Checks.** Run from `web/`, in this order:

| Check | Command | When |
|---|---|---|
| Install | `npm ci` | Only when `node_modules/` is missing (e.g. a fresh worktree) |
| Lint | `npm run lint` | Always |
| Types | `npx next typegen && npx tsc --noEmit` | Always |
| Tests | `npm test` | Always |
| Coverage | `npm run test:coverage` | Always; report coverage of the changed files |
| Build | `npm run build` | Always |
| Audit | `npm audit --omit=dev` | When `package.json` or `package-lock.json` changed |

**Dimensions.** The rules each review dimension checks:

| Dimension | Rules |
|---|---|
| Test coverage | TEST-1..7 |
| Architecture | FS-2..5, NX-1, NX-2, DOMAIN-1..3, DOMAIN-5, DOMAIN-6, DATA-1..3, DATA-9, HTTP-1, HTTP-2, HTTP-6, HTTP-7, HTTP-10 |
| Code style | GEN-5, GEN-6, TS-1..5, FS-1, NX-4, NX-5, UI-1..7, GIT-1, GIT-2 |
| API style | HTTP-3..5, HTTP-8, HTTP-9, DATA-4..8 |
| Security | GEN-4, NX-3, UI-8, DOMAIN-4, DOMAIN-7 |
| Migration safety | GEN-3, GEN-7, GIT-3, GIT-4 |

GEN-1 and GEN-2 are checked before scoring: a failing check (GEN-2) or a change outside `web/` (GEN-1) affects the verdict directly.

**Critical rules.** Breaking these is always 🔴 Critical: GEN-1, GEN-4, NX-3, UI-8.
