import { createApp, defineComponent, h } from "vue";
import { RouterLink } from "vue-router";
import { router } from "./app/router";
import { setupPermission } from "./app/permission";

setupPermission(router);

const App = defineComponent({
  name: "RootApp",
  render() {
    return h("div", { style: "min-height:100vh;background:radial-gradient(circle at 10% 0%,#28475d 0%,#111c24 38%,#0c161d 100%);padding:20px;font-family:'Space Grotesk','Segoe UI','PingFang SC',sans-serif;" }, [
      h("header", { style: "max-width:1200px;margin:0 auto 16px;display:flex;justify-content:space-between;align-items:center;flex-wrap:wrap;gap:10px;" }, [
        h("h1", { style: "margin:0;color:#f1f8fc;font-size:24px;letter-spacing:0.03em;" }, "Aide Admin"),
        h("nav", { style: "display:flex;gap:8px;" }, [
          h(RouterLink, { to: "/dashboard", style: "padding:7px 11px;background:#173243;border:1px solid #365d74;color:#dbecf6;border-radius:8px;text-decoration:none;font-size:13px;" }, { default: () => "Dashboard" }),
          h(RouterLink, { to: "/tasks", style: "padding:7px 11px;background:#173243;border:1px solid #365d74;color:#dbecf6;border-radius:8px;text-decoration:none;font-size:13px;" }, { default: () => "Tasks" }),
          h(RouterLink, { to: "/users", style: "padding:7px 11px;background:#173243;border:1px solid #365d74;color:#dbecf6;border-radius:8px;text-decoration:none;font-size:13px;" }, { default: () => "Users" })
        ])
      ]),
      h("main", { style: "max-width:1200px;margin:0 auto;" }, [h("router-view")])
    ]);
  }
});

createApp(App).use(router).mount("#app");
