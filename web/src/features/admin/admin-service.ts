import { mutationOptions, queryOptions } from "@tanstack/react-query";
import {
  adminApi,
  type AdminCredentials,
  type DashboardFilter,
} from "./admin-api";
import type { AdminAction } from "./admin-data";

class AdminService {
  readonly key = ["admin-dashboard"] as const;

  constructor(private readonly api: typeof adminApi) {}

  dashboard(filter: DashboardFilter) {
    return queryOptions({
      queryKey: [...this.key, filter] as const,
      queryFn: ({ signal }) => this.api.dashboard(filter, signal),
      retry: false,
    });
  }

  login() {
    return mutationOptions({
      mutationFn: (credentials: AdminCredentials) =>
        this.api.login(credentials),
    });
  }

  logout() {
    return mutationOptions({ mutationFn: () => this.api.logout() });
  }

  applyAction() {
    return mutationOptions({
      mutationFn: (action: AdminAction) => this.api.applyAction(action),
      meta: { invalidates: [this.key] },
    });
  }
}

export const adminService = new AdminService(adminApi);
