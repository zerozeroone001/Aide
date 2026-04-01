import type { Router } from "vue-router";
import { tokenStore } from "./store";

export function setupPermission(router: Router): void {
  router.beforeEach((to) => {
    if (to.path === "/login") return true;
    if (!tokenStore.token) return "/login";
    return true;
  });
}
