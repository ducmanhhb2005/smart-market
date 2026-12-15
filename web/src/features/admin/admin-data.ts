export type AccountStatus = "active" | "inactive" | "suspended" | "pending";
export type CatalogKind = "category" | "unit";
export type Account = {
  id: string;
  email: string;
  name: string;
  status: AccountStatus;
  isAdmin: boolean;
};
export type CatalogEntry = { id: string; name: string; kind: CatalogKind };
export type FoodEntry = {
  id: string;
  name: string;
  categoryId: string;
  unitId: string;
  category: string;
  unit: string;
};
export type AuditEvent = {
  id: string;
  action: string;
  actor: string | null;
  createdAt: string;
};
export type Dashboard = {
  userId: string;
  users: Account[];
  page: number;
  total: number;
  summary: { users: number; activeUsers: number; families: number };
  catalog: CatalogEntry[];
  foods?: FoodEntry[];
  ai?: { configured: boolean; model: string };
  audit: AuditEvent[];
};

export type AdminAction =
  | {
      action: "user.status";
      payload: { id: string; status: "active" | "inactive" | "suspended" };
    }
  | { action: "user.role"; payload: { id: string; role: "user" | "admin" } }
  | {
      action: "user.delete" | "catalog.delete" | "food.delete";
      payload: { id: string };
    }
  | {
      action: "food.save";
      payload: {
        id?: string;
        name: string;
        categoryId: string;
        unitId: string;
      };
    }
  | {
      action: "catalog.save";
      payload: { id?: string; kind: CatalogKind; name: string };
    };

export const statusLabel: Record<string, string> = {
  active: "Đang hoạt động",
  inactive: "Đã tắt",
  suspended: "Tạm khóa",
  pending: "Chờ xác thực",
};

export const actionLabel: Record<string, string> = {
  "user.status": "Đổi trạng thái tài khoản",
  "user.role": "Đổi vai trò tài khoản",
  "user.delete": "Xóa tài khoản",
  "catalog.save": "Lưu danh mục / đơn vị",
  "catalog.delete": "Xóa danh mục / đơn vị",
  "food.save": "Lưu thực phẩm trong danh mục",
  "food.delete": "Xóa thực phẩm khỏi danh mục",
  "ai.suggest": "Tạo đề xuất thực đơn AI",
  "family.invite": "Gửi lời mời gia đình",
  "family.create": "Tạo gia đình",
  "family.join": "Yêu cầu vào gia đình",
  "family.review": "Xử lý yêu cầu vào nhóm",
  "family.rename": "Cập nhật tên gia đình",
  "family.leave": "Rời gia đình",
  "family.remove": "Xóa thành viên",
  "family.rotate": "Đổi mã mời",
  "family.cancel": "Hủy yêu cầu tham gia",
  "family.transfer": "Chuyển quyền trưởng nhóm",
  "list.save": "Lưu danh sách đi chợ",
  "list.delete": "Xóa danh sách đi chợ",
  "item.save": "Lưu món cần mua",
  "item.merge": "Thêm hoặc gộp mặt hàng",
  "item.purchase": "Ghi nhận mua thực tế",
  "item.add-shortages": "Thêm nguyên liệu thiếu vào danh sách",
  "item.toggle": "Cập nhật món đã mua",
  "item.delete": "Xóa món cần mua",
  "fridge.save": "Lưu thực phẩm",
  "fridge.delete": "Xóa thực phẩm",
  "fridge.consume": "Ghi nhận sử dụng thực phẩm",
  "recipe.save": "Lưu công thức",
  "recipe.delete": "Xóa công thức",
  "recipe.favorite": "Đổi công thức yêu thích",
  "meal.add": "Thêm món vào bữa ăn",
  "meal.plan.save": "Lưu kế hoạch bữa ăn",
  "meal.save": "Cập nhật món trong bữa ăn",
  "meal.delete": "Bỏ món khỏi bữa ăn",
  "preferences.save": "Cập nhật cài đặt thông báo",
};
