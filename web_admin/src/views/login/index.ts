import { defineComponent, h, ref } from "vue";
import { useRouter } from "vue-router";

import { adminLogin } from "../../api/auth";
import { tokenStore } from "../../app/store";

export const LoginView = defineComponent({
  name: "LoginView",
  setup() {
    const router = useRouter();
    const username = ref("admin");
    const password = ref("123456");
    const error = ref("");

    const submit = async () => {
      try {
        tokenStore.token = await adminLogin(username.value, password.value);
        router.push("/dashboard");
      } catch {
        error.value = "login failed";
      }
    };

    return () =>
      h("div", [
        h("h2", "Admin Login"),
        h("input", {
          value: username.value,
          placeholder: "username",
          onInput: (e: Event) => (username.value = (e.target as HTMLInputElement).value)
        }),
        h("input", {
          value: password.value,
          placeholder: "password",
          type: "password",
          onInput: (e: Event) => (password.value = (e.target as HTMLInputElement).value)
        }),
        h("button", { onClick: submit }, "Login"),
        error.value ? h("p", { style: "color:#c00;" }, error.value) : null
      ]);
  }
});
