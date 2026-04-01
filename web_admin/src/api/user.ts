import { http } from "./http";

export async function fetchAdminUsers(): Promise<Array<{ id: number; username: string }>> {
  const resp = await http.get("/api/v1/admin/users", { headers: { "X-Scope": "admin" } });
  return resp.data as Array<{ id: number; username: string }>;
}
