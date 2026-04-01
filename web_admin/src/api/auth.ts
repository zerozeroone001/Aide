import { http } from "./http";

export async function adminLogin(username: string, password: string): Promise<string> {
  const resp = await http.post("/api/v1/admin/auth/login", { username, password });
  return resp.data.access_token as string;
}
