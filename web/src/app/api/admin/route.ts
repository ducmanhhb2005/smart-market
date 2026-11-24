import { NextRequest, NextResponse } from "next/server";

const accessCookie = "market_admin_access";
const refreshCookie = "market_admin_refresh";
const baseUrl = (
  process.env.MARKET_API_URL ?? "http://localhost:3000/api/v1"
).replace(/\/$/, "");
const cookieOptions = {
  httpOnly: true,
  sameSite: "strict" as const,
  path: "/api/admin",
};

type Tokens = { accessToken: string; refreshToken: string; expiresIn: number };

function backend(path: string, token?: string, body?: unknown) {
  return fetch(`${baseUrl}${path}`, {
    method: body === undefined ? "GET" : "POST",
    headers: {
      ...(token && { Authorization: `Bearer ${token}` }),
      ...(body !== undefined && { "Content-Type": "application/json" }),
    },
    body: body === undefined ? undefined : JSON.stringify(body),
    cache: "no-store",
    signal: AbortSignal.timeout(8000),
  });
}

function message(text: string, status: number) {
  return NextResponse.json(
    { message: text },
    { status, headers: { "Cache-Control": "no-store" } },
  );
}

async function relay(upstream: Response) {
  return new NextResponse(await upstream.text(), {
    status: upstream.status,
    headers: {
      "Content-Type": "application/json",
      "Cache-Control": "no-store",
    },
  });
}

function writeCookies(
  request: NextRequest,
  response: NextResponse,
  tokens?: Tokens,
) {
  const options = {
    ...cookieOptions,
    secure: request.nextUrl.protocol === "https:",
  };
  response.cookies.set(accessCookie, tokens?.accessToken ?? "", {
    ...options,
    maxAge: tokens?.expiresIn ?? 0,
  });
  response.cookies.set(refreshCookie, tokens?.refreshToken ?? "", {
    ...options,
    maxAge: tokens ? 30 * 86400 : 0,
  });
  return response;
}

const pendingRefreshes = new Map<string, Promise<Tokens | undefined>>();

function renew(refreshToken: string) {
  const pending = pendingRefreshes.get(refreshToken);
  if (pending) return pending;
  const renewal = (async () => {
    const result = await backend("/auth/refresh", undefined, { refreshToken });
    if (result.ok) return (await result.json()) as Tokens;
    if (result.status >= 500) throw new Error("Refresh unavailable");
  })().finally(() => pendingRefreshes.delete(refreshToken));
  pendingRefreshes.set(refreshToken, renewal);
  return renewal;
}

async function withSession(
  request: NextRequest,
  operation: (token: string) => Promise<Response>,
) {
  const access = request.cookies.get(accessCookie)?.value;
  if (access) {
    const result = await operation(access);
    if (result.status !== 401) return relay(result);
  }
  const refresh = request.cookies.get(refreshCookie)?.value;
  const tokens = refresh ? await renew(refresh) : undefined;
  if (!tokens)
    return writeCookies(request, message("Phiên đăng nhập đã kết thúc.", 401));
  return writeCookies(
    request,
    await relay(await operation(tokens.accessToken)),
    tokens,
  );
}

export async function GET(request: NextRequest) {
  const query = new URLSearchParams();
  for (const key of ["search", "page"]) {
    const value = request.nextUrl.searchParams.get(key);
    if (value !== null) query.set(key, value);
  }
  try {
    return await withSession(request, (token) =>
      backend(`/market-admin?${query}`, token),
    );
  } catch {
    return message("Chưa kết nối được với máy chủ. Vui lòng thử lại.", 502);
  }
}

export async function POST(request: NextRequest) {
  if (request.headers.get("origin") !== request.nextUrl.origin) {
    return message("Nguồn yêu cầu không hợp lệ.", 403);
  }
  let input: Record<string, unknown> | null;
  try {
    input = await request.json();
  } catch {
    return message("Dữ liệu gửi lên không hợp lệ.", 400);
  }
  try {
    if (input?.operation === "login") {
      const { email, password } = input;
      if (typeof email !== "string" || typeof password !== "string") {
        return message("Vui lòng nhập email và mật khẩu.", 400);
      }
      const result = await backend("/auth/login", undefined, {
        email: email.trim(),
        password,
      });
      if (!result.ok) return relay(result);
      const tokens = (await result.json()) as Tokens;
      const dashboard = await backend("/market-admin", tokens.accessToken);
      if (!dashboard.ok)
        await backend("/auth/logout", tokens.accessToken, {}).catch(
          () => undefined,
        );
      const response = await relay(dashboard);
      return dashboard.ok ? writeCookies(request, response, tokens) : response;
    }
    if (input?.operation === "logout") {
      try {
        let token = request.cookies.get(accessCookie)?.value;
        const refresh = request.cookies.get(refreshCookie)?.value;
        const result = token
          ? await backend("/auth/logout", token, {})
          : undefined;
        if ((!result || result.status === 401) && refresh) {
          token = (await renew(refresh))?.accessToken;
          if (token) await backend("/auth/logout", token, {});
        }
      } catch {
        // The browser session can always be cleared when Nest is unavailable.
      }
      return writeCookies(request, NextResponse.json({ ok: true }));
    }
    if (input?.operation === "action") {
      return await withSession(request, (token) =>
        backend("/market-admin/actions", token, {
          action: input.action,
          payload: input.payload,
        }),
      );
    }
    return message("Thao tác không hợp lệ.", 400);
  } catch {
    return message("Chưa kết nối được với máy chủ. Vui lòng thử lại.", 502);
  }
}
