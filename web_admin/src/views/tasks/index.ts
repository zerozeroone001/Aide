import { defineComponent, h, ref } from "vue";

type TaskStatus = "pending" | "running" | "success" | "failed";

type TaskItem = {
  id: number;
  name: string;
  vendor: string;
  model: string;
  checklist: string;
  description: string;
  runAt: string;
  status: TaskStatus;
  color: string;
};

const modelOptions: Record<string, string[]> = {
  OpenAI: ["gpt-5.4", "gpt-5.4-mini", "gpt-5.3-codex"],
  Anthropic: ["claude-sonnet-4.5", "claude-haiku-4.5"],
  Google: ["gemini-2.5-pro", "gemini-2.5-flash"]
};

const statusMap: Record<TaskStatus, { label: string; color: string; bg: string }> = {
  pending: { label: "待执行", color: "#ffd68c", bg: "#4a3c1f" },
  running: { label: "执行中", color: "#93d3ff", bg: "#1f3f53" },
  success: { label: "已完成", color: "#9aefc8", bg: "#1f4a3b" },
  failed: { label: "失败", color: "#ffb3b3", bg: "#5a272f" }
};

const iconButtonStyle =
  "width:30px;height:30px;border-radius:8px;border:1px solid #3c5b6e;background:#173243;color:#d9ecf8;cursor:pointer;font-size:14px;display:flex;align-items:center;justify-content:center;";
const inputStyle =
  "width:100%;height:38px;border-radius:8px;border:1px solid #36576b;background:#0f1f29;color:#e5f1f8;padding:0 10px;box-sizing:border-box;";

export const TasksView = defineComponent({
  name: "TasksView",
  setup() {
    const tasks = ref<TaskItem[]>([
      {
        id: 1,
        name: "日报总结",
        vendor: "OpenAI",
        model: "gpt-5.4",
        checklist: "读取日报\n总结重点\n输出给运营群",
        description: "每天 18:00 自动汇总当日项目进度并生成简报",
        runAt: "2026-03-26 18:00",
        status: "running",
        color: "#1f4c63"
      },
      {
        id: 2,
        name: "客服质检",
        vendor: "Anthropic",
        model: "claude-sonnet-4.5",
        checklist: "拉取会话\n评分\n输出异常项",
        description: "对客服对话进行质量评分并标记高风险回复",
        runAt: "2026-03-26 21:30",
        status: "pending",
        color: "#3f4f21"
      },
      {
        id: 3,
        name: "周报生成",
        vendor: "Google",
        model: "gemini-2.5-pro",
        checklist: "抓取周数据\n清洗\n生成周报图文",
        description: "每周一 09:00 生成运营周报并发送邮件",
        runAt: "2026-03-24 09:00",
        status: "success",
        color: "#4e2f6d"
      }
    ]);

    const showEdit = ref(false);
    const editingId = ref<number | null>(null);
    const form = ref<TaskItem>({
      id: 0,
      name: "",
      vendor: "OpenAI",
      model: modelOptions.OpenAI[0],
      checklist: "",
      description: "",
      runAt: "",
      status: "pending",
      color: "#20405a"
    });

    const openEdit = (task: TaskItem) => {
      editingId.value = task.id;
      form.value = { ...task };
      showEdit.value = true;
    };

    const closeEdit = () => {
      showEdit.value = false;
      editingId.value = null;
    };

    const onVendorChange = (value: string) => {
      form.value.vendor = value;
      form.value.model = modelOptions[value][0] ?? "";
    };

    const saveEdit = () => {
      if (!editingId.value) return;
      const idx = tasks.value.findIndex((t) => t.id === editingId.value);
      if (idx < 0) return;
      tasks.value[idx] = { ...form.value, id: editingId.value };
      closeEdit();
    };

    const removeTask = (id: number) => {
      tasks.value = tasks.value.filter((t) => t.id !== id);
      if (editingId.value === id) closeEdit();
    };

    return () =>
      h("section", { style: "display:flex;flex-direction:column;gap:14px;padding:4px 0 20px;" }, [
        h("div", [
          h("h2", { style: "margin:0;color:#eff7fc;font-size:22px;" }, "任务页面"),
          h("div", { style: "color:#95afc2;font-size:12px;margin-top:6px;" }, "卡片网格展示任务与执行状态，可在弹窗中编辑任务配置")
        ]),
        h(
          "div",
          { style: "display:grid;grid-template-columns:repeat(auto-fill,minmax(280px,1fr));gap:12px;" },
          tasks.value.map((task) => {
            const st = statusMap[task.status];
            return h("article", { key: task.id, style: `background:linear-gradient(150deg,${task.color},#10202a);border:1px solid #35566a;border-radius:14px;padding:14px;box-shadow:0 10px 26px rgba(0,0,0,0.22);display:flex;flex-direction:column;gap:10px;` }, [
              h("div", { style: "display:flex;justify-content:space-between;gap:10px;align-items:flex-start;" }, [
                h("div", [
                  h("div", { style: "font-size:18px;color:#f3f8fb;font-weight:700;" }, task.name),
                  h("div", { style: "font-size:12px;color:#b4c8d5;margin-top:4px;" }, `${task.vendor} -> ${task.model}`)
                ]),
                h("span", { style: `padding:3px 8px;border-radius:999px;font-size:12px;color:${st.color};background:${st.bg};border:1px solid ${st.color};white-space:nowrap;` }, st.label)
              ]),
              h("div", { style: "font-size:13px;color:#dbe9f2;line-height:1.45;min-height:40px;" }, task.description),
              h("div", { style: "font-size:12px;color:#a7bfcd;" }, `执行时间：${task.runAt}`),
              h("div", { style: "display:flex;gap:8px;padding-top:2px;" }, [
                h(
                  "button",
                  {
                    style: iconButtonStyle,
                    title: "查看",
                    onClick: () => {
                      window.alert(`任务清单：\n${task.checklist}`);
                    }
                  },
                  "👁"
                ),
                h("button", { style: iconButtonStyle, title: "编辑", onClick: () => openEdit(task) }, "✎"),
                h("button", { style: iconButtonStyle, title: "删除", onClick: () => removeTask(task.id) }, "🗑")
              ])
            ]);
          })
        ),
        showEdit.value
          ? h("div", { style: "position:fixed;inset:0;background:rgba(0,0,0,0.52);display:flex;align-items:center;justify-content:center;padding:16px;z-index:50;" }, [
              h("div", { style: "width:min(640px,100%);max-height:90vh;overflow:auto;background:#11212b;border:1px solid #3a5f74;border-radius:14px;padding:16px;box-shadow:0 20px 40px rgba(0,0,0,0.35);" }, [
                h("div", { style: "display:flex;justify-content:space-between;align-items:center;margin-bottom:12px;" }, [
                  h("h3", { style: "margin:0;color:#e8f3fa;font-size:18px;" }, "编辑任务"),
                  h("button", { style: "border:none;background:transparent;color:#bad0de;font-size:18px;cursor:pointer;", onClick: closeEdit }, "×")
                ]),
                h("div", { style: "display:grid;grid-template-columns:1fr 1fr;gap:10px;" }, [
                  h("label", { style: "display:flex;flex-direction:column;gap:6px;color:#bad0de;font-size:13px;" }, [
                    h("span", "名称"),
                    h("input", {
                      style: inputStyle,
                      value: form.value.name,
                      onInput: (e: Event) => (form.value.name = (e.target as HTMLInputElement).value)
                    })
                  ]),
                  h("label", { style: "display:flex;flex-direction:column;gap:6px;color:#bad0de;font-size:13px;" }, [
                    h("span", "模型 (厂商 -> 模型)"),
                    h("div", { style: "display:grid;grid-template-columns:1fr 1fr;gap:8px;" }, [
                      h(
                        "select",
                        {
                          style: inputStyle,
                          value: form.value.vendor,
                          onChange: (e: Event) => onVendorChange((e.target as HTMLSelectElement).value)
                        },
                        Object.keys(modelOptions).map((vendor) => h("option", { value: vendor }, vendor))
                      ),
                      h(
                        "select",
                        {
                          style: inputStyle,
                          value: form.value.model,
                          onChange: (e: Event) => (form.value.model = (e.target as HTMLSelectElement).value)
                        },
                        (modelOptions[form.value.vendor] ?? []).map((m) => h("option", { value: m }, m))
                      )
                    ])
                  ]),
                  h("label", { style: "display:flex;flex-direction:column;gap:6px;color:#bad0de;font-size:13px;grid-column:1 / -1;" }, [
                    h("span", "任务清单"),
                    h("textarea", {
                      style: "width:100%;border-radius:8px;border:1px solid #36576b;background:#0f1f29;color:#e5f1f8;padding:10px;box-sizing:border-box;min-height:90px;resize:vertical;",
                      value: form.value.checklist,
                      onInput: (e: Event) => (form.value.checklist = (e.target as HTMLTextAreaElement).value)
                    })
                  ]),
                  h("label", { style: "display:flex;flex-direction:column;gap:6px;color:#bad0de;font-size:13px;grid-column:1 / -1;" }, [
                    h("span", "描述"),
                    h("textarea", {
                      style: "width:100%;border-radius:8px;border:1px solid #36576b;background:#0f1f29;color:#e5f1f8;padding:10px;box-sizing:border-box;min-height:75px;resize:vertical;",
                      value: form.value.description,
                      onInput: (e: Event) => (form.value.description = (e.target as HTMLTextAreaElement).value)
                    })
                  ]),
                  h("label", { style: "display:flex;flex-direction:column;gap:6px;color:#bad0de;font-size:13px;" }, [
                    h("span", "执行时间"),
                    h("input", {
                      type: "datetime-local",
                      style: inputStyle,
                      value: form.value.runAt.replace(" ", "T"),
                      onInput: (e: Event) => (form.value.runAt = ((e.target as HTMLInputElement).value || "").replace("T", " "))
                    })
                  ]),
                  h("label", { style: "display:flex;flex-direction:column;gap:6px;color:#bad0de;font-size:13px;" }, [
                    h("span", "任务卡片颜色"),
                    h("div", { style: "display:flex;align-items:center;gap:10px;" }, [
                      h("input", {
                        type: "color",
                        style: "width:52px;height:38px;padding:0;border:none;background:transparent;cursor:pointer;",
                        value: form.value.color,
                        onInput: (e: Event) => (form.value.color = (e.target as HTMLInputElement).value)
                      }),
                      h("span", { style: "font-size:12px;color:#a7bfcd;" }, form.value.color)
                    ])
                  ])
                ]),
                h("div", { style: "display:flex;justify-content:flex-end;gap:8px;margin-top:14px;" }, [
                  h("button", { style: "padding:8px 12px;border-radius:8px;border:1px solid #36576b;background:#122733;color:#d0e3ef;cursor:pointer;", onClick: closeEdit }, "取消"),
                  h("button", { style: "padding:8px 12px;border-radius:8px;border:1px solid #2d6a4f;background:#1f6c4c;color:#def6e9;cursor:pointer;", onClick: saveEdit }, "保存")
                ])
              ])
            ])
          : null
      ]);
  }
});
