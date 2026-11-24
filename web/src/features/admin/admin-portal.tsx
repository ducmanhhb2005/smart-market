"use client";

import { useState, type FormEvent, type ReactNode } from "react";
import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import {
  ArrowRight,
  ShoppingBasket,
  ClipboardList,
  House,
  LayoutDashboard,
  LogOut,
  RefreshCw,
  Ruler,
  ShieldCheck,
  Tags,
  UserCheck,
  Users,
} from "lucide-react";
import { Button } from "@/components/ui/button";
import { HttpClient } from "@/lib/http/http-client";
import { HttpError } from "@/lib/http/http-error";
import { type AdminAction, type Dashboard } from "./admin-data";
import {
  Accounts,
  Audit,
  Catalog,
  fieldClass,
  panelClass,
} from "./admin-views";

const client = new HttpClient({ baseUrl: "" });
const address = "/api/admin";
const rootKey = ["admin-dashboard"];
const firstPage = { search: "", page: 1 };
const navigation = [
  { id: "overview", label: "Tổng quan", icon: LayoutDashboard },
  { id: "accounts", label: "Tài khoản", icon: Users },
  { id: "category", label: "Danh mục", icon: Tags },
  { id: "unit", label: "Đơn vị đo", icon: Ruler },
  { id: "audit", label: "Nhật ký", icon: ClipboardList },
] as const;
type Section = (typeof navigation)[number]["id"];

function Brand() {
  return (
    <div className="flex items-center gap-3">
      <span className="grid size-11 shrink-0 place-items-center rounded-2xl bg-primary text-primary-foreground">
        <ShoppingBasket className="size-6" />
      </span>
      <div>
        <p className="font-bold tracking-tight">Đi chợ thông minh</p>
        <p className="text-xs text-muted-foreground">Trang quản trị</p>
      </div>
    </div>
  );
}

function errorText(error: unknown) {
  if (error instanceof HttpError) {
    if (error.status === 403)
      return "Tài khoản chưa có quyền quản trị hoặc thao tác này bị giới hạn.";
    return error.message;
  }
  return "Không kết nối được. Vui lòng thử lại.";
}

function SignIn({
  login,
  busy,
  error,
}: {
  login: (input: { email: string; password: string }) => void;
  busy: boolean;
  error: string;
}) {
  function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const fields = new FormData(event.currentTarget);
    login({
      email: String(fields.get("email")),
      password: String(fields.get("password")),
    });
  }
  return (
    <main className="grid min-h-dvh place-items-center bg-[radial-gradient(ellipse_at_top_right,#d9f3e6,transparent_60%)] px-5 py-10">
      <div className="w-full max-w-md">
        <div className="mb-7">
          <Brand />
        </div>
        <section className={panelClass + " p-7 sm:p-9"}>
          <span className="grid size-11 place-items-center rounded-xl bg-secondary text-primary">
            <ShieldCheck className="size-6" />
          </span>
          <h1 className="mt-5 text-2xl font-bold tracking-tight">
            Đăng nhập quản trị
          </h1>
          <p className="mt-2 text-sm text-muted-foreground">
            Sử dụng tài khoản đã được cấp quyền quản trị.
          </p>
          <form className="mt-6 grid gap-4" onSubmit={submit}>
            <label className="grid gap-2 text-sm font-medium">
              Email
              <input
                className={fieldClass}
                name="email"
                type="email"
                required
                maxLength={254}
                autoComplete="username"
                placeholder="ten@vidu.vn"
              />
            </label>
            <label className="grid gap-2 text-sm font-medium">
              Mật khẩu
              <input
                className={fieldClass}
                name="password"
                type="password"
                required
                maxLength={128}
                autoComplete="current-password"
              />
            </label>
            {error && (
              <p
                role="alert"
                className="rounded-xl bg-destructive/10 px-3 py-2 text-sm text-destructive"
              >
                {error}
              </p>
            )}
            <Button
              className="mt-1 h-11 justify-between px-4"
              type="submit"
              disabled={busy}
            >
              {busy ? "Đang đăng nhập…" : "Đăng nhập"}
              <ArrowRight />
            </Button>
          </form>
        </section>
      </div>
    </main>
  );
}

function Overview({
  dashboard,
  navigate,
}: {
  dashboard: Dashboard;
  navigate: (section: Section) => void;
}) {
  const stats = [
    { label: "Tổng tài khoản", value: dashboard.summary.users, icon: Users },
    {
      label: "Đang hoạt động",
      value: dashboard.summary.activeUsers,
      icon: UserCheck,
    },
    { label: "Nhóm gia đình", value: dashboard.summary.families, icon: House },
  ];
  return (
    <div className="grid gap-6">
      <div className="grid gap-4 sm:grid-cols-3">
        {stats.map(({ label, value, icon: Icon }) => (
          <div key={label} className={panelClass + " p-5 sm:p-6"}>
            <span className="grid size-10 place-items-center rounded-xl bg-secondary text-primary">
              <Icon className="size-5" />
            </span>
            <p className="mt-5 text-sm text-muted-foreground">{label}</p>
            <p className="mt-1 text-3xl font-bold tracking-tight tabular-nums">
              {value.toLocaleString("vi-VN")}
            </p>
          </div>
        ))}
      </div>
      <section className={panelClass}>
        <div className="flex items-center justify-between gap-3 border-b px-5 py-4 sm:px-6">
          <h2 className="font-semibold">Hoạt động gần đây</h2>
          <Button
            variant="ghost"
            className="text-primary"
            onClick={() => navigate("audit")}
          >
            Xem nhật ký
            <ArrowRight />
          </Button>
        </div>
        <Audit rows={dashboard.audit.slice(0, 6)} />
      </section>
    </div>
  );
}

export function AdminPortal() {
  const queries = useQueryClient();
  const [section, setSection] = useState<Section>("overview");
  const [filter, setFilter] = useState(firstPage);
  const [rejected, setRejected] = useState(false);
  const [feedback, setFeedback] = useState<{
    success: boolean;
    message: string;
  }>();
  const dashboard = useQuery({
    queryKey: [...rootKey, filter],
    queryFn: ({ signal }) =>
      client.get<Dashboard>(address, { params: filter, signal }),
    retry: false,
    enabled: !rejected,
    placeholderData: (previous) => previous,
  });
  const login = useMutation({
    mutationFn: (input: { email: string; password: string }) =>
      client.post<Dashboard, object>(address, { operation: "login", ...input }),
    onSuccess: (data) => {
      queries.setQueryData([...rootKey, firstPage], data);
      setFilter(firstPage);
      setSection("overview");
      setFeedback(undefined);
      setRejected(false);
    },
  });
  const logout = useMutation({
    mutationFn: () =>
      client.post<{ ok: true }, object>(address, { operation: "logout" }),
    onSuccess: () => {
      setRejected(true);
      login.reset();
      queries.removeQueries({ queryKey: rootKey });
    },
    onError: (error) =>
      setFeedback({ success: false, message: errorText(error) }),
  });
  const change = useMutation({
    mutationFn: (operation: AdminAction) =>
      client.post<{ ok: true }, object>(address, {
        operation: "action",
        ...operation,
      }),
  });

  async function act(operation: AdminAction) {
    try {
      await change.mutateAsync(operation);
      const result = await dashboard.refetch();
      if (result.data && !result.data.users.length && filter.page > 1)
        setFilter((previous) => ({ ...previous, page: previous.page - 1 }));
      setFeedback({ success: true, message: "Đã lưu thay đổi." });
      return true;
    } catch (error) {
      if (error instanceof HttpError && error.status === 401) {
        setRejected(true);
        queries.removeQueries({ queryKey: rootKey });
      }
      setFeedback({ success: false, message: errorText(error) });
      return false;
    }
  }

  const authStatus =
    dashboard.error instanceof HttpError ? dashboard.error.status : undefined;
  if (rejected || authStatus === 401 || authStatus === 403) {
    return (
      <SignIn
        login={login.mutate}
        busy={login.isPending}
        error={
          login.error
            ? errorText(login.error)
            : authStatus === 403
              ? errorText(dashboard.error)
              : ""
        }
      />
    );
  }
  if (!dashboard.data)
    return (
      <main className="grid min-h-dvh place-items-center p-6">
        <div className={panelClass + " grid justify-items-center gap-4 p-7"}>
          <Brand />
          {dashboard.error ? (
            <>
              <p role="alert" className="text-sm text-destructive">
                {errorText(dashboard.error)}
              </p>
              <Button onClick={() => void dashboard.refetch()}>
                <RefreshCw />
                Thử lại
              </Button>
            </>
          ) : (
            <p role="status" className="text-sm text-muted-foreground">
              Đang tải trang quản trị…
            </p>
          )}
        </div>
      </main>
    );

  const data = dashboard.data;
  const busy = dashboard.isFetching || change.isPending || logout.isPending;
  const label = navigation.find((item) => item.id === section)?.label;
  const content: Record<Section, ReactNode> = {
    overview: <Overview dashboard={data} navigate={setSection} />,
    accounts: (
      <Accounts
        data={data}
        busy={busy}
        search={filter.search}
        onSearch={(search) => setFilter({ search, page: 1 })}
        onPage={(page) => setFilter({ ...filter, page })}
        act={act}
      />
    ),
    category: (
      <Catalog
        key="categories"
        data={data}
        kind="category"
        busy={busy}
        act={act}
      />
    ),
    unit: <Catalog key="units" data={data} kind="unit" busy={busy} act={act} />,
    audit: (
      <section className={panelClass}>
        <div className="border-b px-6 py-4">
          <h2 className="font-semibold">Hoạt động gần nhất</h2>
        </div>
        <Audit rows={data.audit} />
      </section>
    ),
  };

  return (
    <div className="min-h-dvh lg:grid lg:grid-cols-[15rem_minmax(0,1fr)]">
      <aside className="border-b bg-card px-4 py-4 sm:px-6 lg:sticky lg:top-0 lg:flex lg:h-dvh lg:flex-col lg:border-r lg:border-b-0 lg:px-4 lg:py-6">
        <div className="flex items-center justify-between gap-3 lg:px-2">
          <Brand />
          <Button
            variant="ghost"
            size="icon"
            className="lg:hidden"
            aria-label="Đăng xuất"
            disabled={busy}
            onClick={() => logout.mutate()}
          >
            <LogOut />
          </Button>
        </div>
        <nav
          aria-label="Quản trị"
          className="mt-4 flex gap-1 overflow-auto lg:mt-9 lg:flex-col"
        >
          {navigation.map(({ id, label, icon: Icon }) => (
            <Button
              key={id}
              variant="ghost"
              aria-current={id === section ? "page" : undefined}
              className={
                "h-10 justify-start px-3 " +
                (id === section
                  ? "bg-secondary text-primary"
                  : "text-muted-foreground")
              }
              onClick={() => {
                setSection(id);
                setFeedback(undefined);
              }}
            >
              <Icon />
              {label}
            </Button>
          ))}
        </nav>
        <Button
          variant="ghost"
          className="mt-auto hidden h-10 justify-start px-3 text-muted-foreground lg:flex"
          disabled={busy}
          onClick={() => logout.mutate()}
        >
          <LogOut />
          Đăng xuất
        </Button>
      </aside>
      <main className="mx-auto w-full max-w-7xl px-4 py-7 sm:px-8 lg:px-10 lg:py-9">
        <header className="mb-6 flex items-center justify-between gap-3">
          <h1 className="text-2xl font-bold tracking-tight sm:text-3xl">
            {label}
          </h1>
          <Button
            variant="outline"
            disabled={busy}
            onClick={() => void dashboard.refetch()}
          >
            <RefreshCw />
            Làm mới
          </Button>
        </header>
        {(feedback || dashboard.error) && (
          <p
            role={feedback?.success ? "status" : "alert"}
            className={
              "mb-5 rounded-xl px-4 py-3 text-sm " +
              (feedback?.success
                ? "bg-secondary text-secondary-foreground"
                : "bg-destructive/10 text-destructive")
            }
          >
            {feedback?.message ?? errorText(dashboard.error)}
          </p>
        )}
        {content[section]}
      </main>
    </div>
  );
}
