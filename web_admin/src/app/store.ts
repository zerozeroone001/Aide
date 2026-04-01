export const tokenStore = {
  get token(): string {
    return localStorage.getItem("admin_token") ?? "";
  },
  set token(v: string) {
    localStorage.setItem("admin_token", v);
  }
};
