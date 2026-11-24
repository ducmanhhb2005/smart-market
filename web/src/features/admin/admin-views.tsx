"use client";

import { useState, type FormEvent, type ReactNode } from "react";
import {
  ArrowLeft,
  ArrowRight,
  ClipboardList,
  Pencil,
  Plus,
  Search,
  ShieldCheck,
  Trash2,
} from "lucide-react";
import { Button } from "@/components/ui/button";
import {
  actionLabel,
  statusLabel,
  type AdminAction,
  type AuditEvent,
  type CatalogKind,
  type Dashboard,
} from "./admin-data";

export const fieldClass =
  "h-11 w-full min-w-0 rounded-xl border bg-card px-3 text-sm outline-none focus:border-ring focus:ring-2 focus:ring-ring/25";
export const panelClass =
  "rounded-2xl border bg-card shadow-[0_10px_28px_-23px_#284b39]";

const when = new Intl.DateTimeFormat("vi-VN", {
  dateStyle: "medium",
  timeStyle: "short",
  timeZone: "Asia/Ho_Chi_Minh",
});

export function Empty({ children }: { children: ReactNode }) {
  return (
    <div className="flex flex-col items-center gap-3 px-5 py-12 text-center text-sm text-muted-foreground">
      <ClipboardList className="size-7" />
      {children}
    </div>
  );
}

export function Audit({ rows }: { rows: AuditEvent[] }) {
  if (!rows.length) return <Empty>Chưa có hoạt động được ghi nhận.</Empty>;
  return (
    <ul className="divide-y">
      {rows.map((event) => (
        <li
          key={event.id}
          className="flex flex-wrap items-center gap-3 px-5 py-4 sm:flex-nowrap sm:px-6"
        >
          <span className="grid size-9 shrink-0 place-items-center rounded-xl bg-secondary text-primary">
            <ClipboardList className="size-4" />
          </span>
          <div className="min-w-0 grow">
            <p className="text-sm font-semibold">
              {actionLabel[event.action] ?? event.action}
            </p>
            <p className="mt-0.5 truncate text-xs text-muted-foreground">
              {event.actor ?? "Hệ thống"}
            </p>
          </div>
          <time
            dateTime={event.createdAt}
            className="text-xs text-muted-foreground"
          >
            {when.format(new Date(event.createdAt))}
          </time>
        </li>
      ))}
    </ul>
  );
}

type Act = (action: AdminAction) => Promise<boolean>;

export function Accounts({
  data,
  busy,
  search,
  onSearch,
  onPage,
  act,
}: {
  data: Dashboard;
  busy: boolean;
  search: string;
  onSearch: (search: string) => void;
  onPage: (page: number) => void;
  act: Act;
}) {
  const [query, setQuery] = useState(search);
  const numPages = Math.max(1, Math.ceil(data.total / 20));
  return (
    <section className={panelClass} aria-label="Danh sách tài khoản">
      <form
        className="flex flex-wrap items-end justify-between gap-3 border-b p-5 sm:px-6"
        onSubmit={(event) => {
          event.preventDefault();
          onSearch(query);
        }}
      >
        <div>
          <h2 className="font-semibold">Danh sách tài khoản</h2>
          <p className="mt-1 text-sm text-muted-foreground">
            {data.total} tài khoản
          </p>
        </div>
        <div className="flex w-full items-center gap-2 sm:w-auto">
          <input
            className={fieldClass}
            type="search"
            maxLength={120}
            aria-label="Tên hoặc email"
            placeholder="Tên hoặc email"
            value={query}
            onChange={(event) => setQuery(event.target.value)}
          />
          <Button type="submit" disabled={busy} className="h-11 px-4">
            <Search />
            Tìm
          </Button>
        </div>
      </form>
      {data.users.length === 0 ? (
        <Empty>Không tìm thấy tài khoản.</Empty>
      ) : (
        <div className="overflow-auto">
          <table className="w-full min-w-190 text-left text-sm">
            <thead className="border-b bg-muted/50 text-xs text-muted-foreground">
              <tr>
                <th className="px-6 py-3 font-medium">Tài khoản</th>
                <th className="px-3 py-3 font-medium">Trạng thái</th>
                <th className="px-3 py-3 font-medium">Vai trò</th>
                <th className="px-6 py-3 text-right font-medium">Thao tác</th>
              </tr>
            </thead>
            <tbody className="divide-y">
              {data.users.map((user) => {
                const self = user.id === data.userId;
                return (
                  <tr key={user.id}>
                    <td className="max-w-75 px-6 py-4">
                      <p className="truncate font-semibold">
                        {user.name}
                        {self && (
                          <span className="ml-2 text-xs font-normal text-muted-foreground">
                            Bạn
                          </span>
                        )}
                      </p>
                      <p className="mt-1 truncate text-xs text-muted-foreground">
                        {user.email}
                      </p>
                    </td>
                    <td className="px-3 py-4">
                      <span
                        className={`rounded-full px-2.5 py-1 text-xs font-medium ${user.status === "active" ? "bg-secondary text-secondary-foreground" : "bg-muted text-muted-foreground"}`}
                      >
                        {statusLabel[user.status] ?? user.status}
                      </span>
                    </td>
                    <td className="px-3 py-4">
                      {user.isAdmin ? (
                        <span className="inline-flex items-center gap-1.5 font-medium text-primary">
                          <ShieldCheck className="size-4" />
                          Quản trị viên
                        </span>
                      ) : (
                        "Người dùng"
                      )}
                    </td>
                    <td className="px-6 py-4">
                      <div className="flex justify-end gap-2">
                        {!self && (
                          <>
                            <select
                              aria-label={`Thao tác cho ${user.email}`}
                              className="h-8 rounded-lg border bg-card px-2 text-xs"
                              disabled={busy}
                              value=""
                              onChange={(event) => {
                                const change = event.target.value;
                                if (change === "admin" || change === "user") {
                                  if (
                                    window.confirm(
                                      `Đổi vai trò của ${user.email}?`,
                                    )
                                  )
                                    void act({
                                      action: "user.role",
                                      payload: { id: user.id, role: change },
                                    });
                                } else if (
                                  change === "active" ||
                                  change === "inactive" ||
                                  change === "suspended"
                                ) {
                                  if (
                                    window.confirm(
                                      `Đổi trạng thái của ${user.email} thành ${statusLabel[change].toLowerCase()}?`,
                                    )
                                  )
                                    void act({
                                      action: "user.status",
                                      payload: { id: user.id, status: change },
                                    });
                                }
                              }}
                            >
                              <option value="" disabled>
                                Chọn thao tác
                              </option>
                              <option value={user.isAdmin ? "user" : "admin"}>
                                {user.isAdmin
                                  ? "Chuyển thành người dùng"
                                  : "Cấp quyền quản trị"}
                              </option>
                              {user.status !== "pending" &&
                                user.status !== "active" && (
                                  <option value="active">Kích hoạt</option>
                                )}
                              {user.status !== "pending" &&
                                user.status !== "suspended" && (
                                  <option value="suspended">Tạm khóa</option>
                                )}
                              {user.status !== "pending" &&
                                user.status !== "inactive" && (
                                  <option value="inactive">
                                    Tắt tài khoản
                                  </option>
                                )}
                            </select>
                            <Button
                              variant="destructive"
                              size="icon"
                              disabled={busy}
                              aria-label={`Xóa ${user.email}`}
                              onClick={() => {
                                if (
                                  window.confirm(`Xóa tài khoản ${user.email}?`)
                                )
                                  void act({
                                    action: "user.delete",
                                    payload: { id: user.id },
                                  });
                              }}
                            >
                              <Trash2 />
                            </Button>
                          </>
                        )}
                      </div>
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      )}
      <div className="flex items-center justify-between gap-3 border-t px-5 py-4 text-sm sm:px-6">
        <span className="text-muted-foreground">
          Trang {data.page} / {numPages}
        </span>
        <div className="flex gap-2">
          <Button
            variant="outline"
            disabled={busy || data.page <= 1}
            onClick={() => onPage(data.page - 1)}
          >
            <ArrowLeft />
            Trước
          </Button>
          <Button
            variant="outline"
            disabled={busy || data.page >= numPages}
            onClick={() => onPage(data.page + 1)}
          >
            Sau
            <ArrowRight />
          </Button>
        </div>
      </div>
    </section>
  );
}

export function Catalog({
  data,
  kind,
  busy,
  act,
}: {
  data: Dashboard;
  kind: CatalogKind;
  busy: boolean;
  act: Act;
}) {
  const title = kind === "category" ? "Danh mục thực phẩm" : "Đơn vị đo";
  const [edit, setEdit] = useState<{ id?: string; name: string }>();
  const rows = data.catalog.filter((item) => item.kind === kind);
  async function save(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (
      edit &&
      (await act({
        action: "catalog.save",
        payload: { ...edit, name: edit.name.trim(), kind },
      }))
    )
      setEdit(undefined);
  }
  return (
    <section className={panelClass} aria-label={title}>
      <div className="flex items-center justify-between gap-3 border-b p-5 sm:px-6">
        <div>
          <h2 className="font-semibold">{title}</h2>
          <p className="mt-1 text-sm text-muted-foreground">
            {rows.length} mục
          </p>
        </div>
        <Button size="lg" onClick={() => setEdit({ name: "" })} disabled={busy}>
          <Plus />
          Thêm mới
        </Button>
      </div>
      {edit && (
        <form
          onSubmit={save}
          className="flex flex-wrap items-end gap-2 border-b bg-muted/45 p-5 sm:px-6"
        >
          <label className="grid min-w-56 grow gap-2 text-sm font-medium">
            {edit.id ? "Tên mới" : "Tên"}
            <input
              className={fieldClass}
              required
              maxLength={60}
              value={edit.name}
              onChange={(event) =>
                setEdit({ ...edit, name: event.target.value })
              }
            />
          </label>
          <Button
            className="h-11 px-4"
            type="submit"
            disabled={busy || !edit.name.trim()}
          >
            Lưu
          </Button>
          <Button
            className="h-11 px-4"
            variant="outline"
            onClick={() => setEdit(undefined)}
            disabled={busy}
          >
            Hủy
          </Button>
        </form>
      )}
      {rows.length ? (
        <ul className="divide-y">
          {rows.map((item) => (
            <li
              key={item.id}
              className="flex items-center justify-between gap-2 px-5 py-3 text-sm sm:px-6"
            >
              <span className="font-medium">{item.name}</span>
              <div className="flex gap-2">
                <Button
                  variant="ghost"
                  size="icon"
                  disabled={busy}
                  aria-label={`Sửa ${item.name}`}
                  onClick={() => setEdit({ id: item.id, name: item.name })}
                >
                  <Pencil />
                </Button>
                <Button
                  variant="ghost"
                  size="icon"
                  className="text-destructive"
                  disabled={busy}
                  aria-label={`Xóa ${item.name}`}
                  onClick={() => {
                    if (window.confirm(`Xóa mục ${item.name}?`))
                      void act({
                        action: "catalog.delete",
                        payload: { id: item.id },
                      });
                  }}
                >
                  <Trash2 />
                </Button>
              </div>
            </li>
          ))}
        </ul>
      ) : (
        <Empty>Danh sách đang trống.</Empty>
      )}
    </section>
  );
}
