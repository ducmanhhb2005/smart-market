import { HttpClient } from "@/lib/http/http-client";
import type { AdminAction, Dashboard } from "./admin-data";

export type AdminCredentials = { email: string; password: string };
export type DashboardFilter = { search: string; page: number };

const address = "/api/admin";

class AdminApi {
  constructor(private readonly client: HttpClient) {}

  dashboard(filter: DashboardFilter, signal?: AbortSignal) {
    return this.client.get<Dashboard>(address, { params: filter, signal });
  }

  login(credentials: AdminCredentials) {
    return this.client.post<Dashboard, object>(address, {
      operation: "login",
      ...credentials,
    });
  }

  logout() {
    return this.client.post<{ ok: true }, object>(address, {
      operation: "logout",
    });
  }

  applyAction(action: AdminAction) {
    return this.client.post<{ ok: true }, object>(address, {
      operation: "action",
      ...action,
    });
  }
}

export const adminApi = new AdminApi(new HttpClient({ baseUrl: "" }));
