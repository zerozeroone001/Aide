import { createRouter, createWebHistory } from "vue-router";
import { DashboardView } from "../views/dashboard";
import { LoginView } from "../views/login";
import { TasksView } from "../views/tasks";
import { UserView } from "../views/user";

export const router = createRouter({
  history: createWebHistory(),
  routes: [
    { path: "/", redirect: "/dashboard" },
    { path: "/login", component: LoginView },
    { path: "/dashboard", component: DashboardView },
    { path: "/tasks", component: TasksView },
    { path: "/users", component: UserView }
  ]
});
