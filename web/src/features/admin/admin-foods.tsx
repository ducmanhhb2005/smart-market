"use client";

import { useState, type FormEvent } from "react";
import { Pencil, Plus, Trash2 } from "lucide-react";
import { Button } from "@/components/ui/button";
import { type AdminAction, type Dashboard } from "./admin-data";
import { Empty, fieldClass, panelClass } from "./admin-views";

type FoodDraft = {
  id?: string;
  name: string;
  categoryId: string;
  unitId: string;
};

export function Foods({
  data,
  busy,
  act,
}: {
  data: Dashboard;
  busy: boolean;
  act: (action: AdminAction) => Promise<boolean>;
}) {
  const [draft, setDraft] = useState<FoodDraft>();
  const categories = data.catalog.filter(({ kind }) => kind === "category");
  const units = data.catalog.filter(({ kind }) => kind === "unit");
  const foods = data.foods ?? [];
  async function save(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (!draft?.name.trim() || !draft.categoryId || !draft.unitId) return;
    if (
      await act({
        action: "food.save",
        payload: { ...draft, name: draft.name.trim() },
      })
    ) {
      setDraft(undefined);
    }
  }

  return (
    <section className={panelClass} aria-label="Thực phẩm">
      <div className="flex items-center justify-between gap-4 border-b p-5 sm:px-6">
        <div>
          <h2 className="font-semibold">Thực phẩm</h2>
          <p className="text-sm text-muted-foreground">
            {foods.length} mục hiển thị trong tìm kiếm trên app
          </p>
        </div>
        <Button
          disabled={busy || !categories.length || !units.length}
          onClick={() =>
            setDraft({
              name: "",
              categoryId: categories[0]?.id ?? "",
              unitId: units[0]?.id ?? "",
            })
          }
        >
          <Plus />
          Thêm thực phẩm
        </Button>
      </div>
      {draft && (
        <form
          onSubmit={save}
          className="flex flex-wrap items-end gap-3 border-b bg-muted/45 p-5 sm:px-6"
        >
          <label className="grid min-w-48 grow gap-2 text-sm">
            Tên thực phẩm
            <input
              className={fieldClass}
              value={draft.name}
              maxLength={120}
              required
              onChange={(event) =>
                setDraft({ ...draft, name: event.target.value })
              }
            />
          </label>
          <label className="grid gap-2 text-sm">
            Danh mục
            <select
              className={fieldClass}
              value={draft.categoryId}
              required
              onChange={(event) =>
                setDraft({ ...draft, categoryId: event.target.value })
              }
            >
              {categories.map(({ id, name }) => (
                <option key={id} value={id}>
                  {name}
                </option>
              ))}
            </select>
          </label>
          <label className="grid gap-2 text-sm">
            Đơn vị đo
            <select
              className={fieldClass}
              value={draft.unitId}
              required
              onChange={(event) =>
                setDraft({ ...draft, unitId: event.target.value })
              }
            >
              {units.map(({ id, name }) => (
                <option key={id} value={id}>
                  {name}
                </option>
              ))}
            </select>
          </label>
          <Button type="submit" disabled={busy || !draft.name.trim()}>
            Lưu
          </Button>
          <Button
            type="button"
            variant="outline"
            onClick={() => setDraft(undefined)}
          >
            Hủy
          </Button>
        </form>
      )}
      {foods.length ? (
        <ul className="divide-y">
          {foods.map(({ id, name, category, unit, categoryId, unitId }) => (
            <li
              className="flex items-center justify-between gap-3 px-5 py-3 sm:px-6"
              key={id}
            >
              <div>
                <p className="text-sm font-medium">{name}</p>
                <p className="text-xs text-muted-foreground">
                  {category} · {unit}
                </p>
              </div>
              <div className="flex gap-2">
                <Button
                  variant="ghost"
                  size="icon"
                  disabled={busy}
                  aria-label={`Sửa ${name}`}
                  onClick={() => setDraft({ id, name, categoryId, unitId })}
                >
                  <Pencil />
                </Button>
                <Button
                  variant="ghost"
                  size="icon"
                  disabled={busy}
                  className="text-destructive"
                  aria-label={`Xóa ${name}`}
                  onClick={() => {
                    if (
                      window.confirm(`Xóa ${name} khỏi danh mục thực phẩm?`)
                    ) {
                      void act({ action: "food.delete", payload: { id } });
                    }
                  }}
                >
                  <Trash2 />
                </Button>
              </div>
            </li>
          ))}
        </ul>
      ) : (
        <Empty>Chưa có thực phẩm trong danh mục.</Empty>
      )}
    </section>
  );
}
