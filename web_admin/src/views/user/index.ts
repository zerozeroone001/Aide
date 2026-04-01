import { defineComponent, h, onMounted, ref } from "vue";

import { fetchAdminUsers } from "../../api/user";

export const UserView = defineComponent({
  name: "UserView",
  setup() {
    const users = ref<Array<{ id: number; username: string }>>([]);

    onMounted(async () => {
      users.value = await fetchAdminUsers();
    });

    return () =>
      h("div", [
        h("h2", "Users"),
        h(
          "ul",
          users.value.map((u) => h("li", `${u.id} - ${u.username}`))
        )
      ]);
  }
});
