import { defineComponent, h, onMounted, ref } from "vue";
import type { PropType } from "vue";

import { fetchDashboardOverview } from "../../api/dashboard";
import type { DashboardOverview } from "../../api/dashboard";

const panelStyle =
  "background:linear-gradient(145deg,#13252f,#111f28);border:1px solid #2f4e5f;border-radius:14px;padding:14px;box-shadow:0 10px 30px rgba(0,0,0,0.25);";
const titleStyle = "font-size:12px;letter-spacing:0.05em;text-transform:uppercase;color:#86a6b8;";
const valueStyle = "font-size:26px;font-weight:700;color:#ecf4f9;margin-top:6px;";
const subStyle = "font-size:12px;color:#a6bdcb;margin-top:6px;";

const MetricCard = defineComponent({
  name: "MetricCard",
  props: {
    title: { type: String, required: true },
    value: { type: String, required: true },
    sub: { type: String, required: true }
  },
  setup(props) {
    return () =>
      h("div", { style: panelStyle }, [h("div", { style: titleStyle }, props.title), h("div", { style: valueStyle }, props.value), h("div", { style: subStyle }, props.sub)]);
  }
});

const RatioList = defineComponent({
  name: "RatioList",
  props: {
    data: { type: Array as PropType<Array<{ name: string; requests: number }>>, required: true },
    accent: { type: String, default: "#2ad6a0" }
  },
  setup(props) {
    return () => {
      const total = props.data.reduce((acc, cur) => acc + cur.requests, 0);
      return h(
        "div",
        { style: `${panelStyle} display:flex;flex-direction:column;gap:10px;` },
        props.data.map((item) => {
          const ratio = total ? (item.requests / total) * 100 : 0;
          return h("div", [
            h("div", { style: "display:flex;justify-content:space-between;font-size:13px;color:#d5e5ef;" }, [h("span", item.name), h("span", `${ratio.toFixed(1)}%`)]),
            h("div", { style: "height:8px;background:#1b313d;border-radius:999px;overflow:hidden;" }, [
              h("div", { style: `height:100%;width:${ratio}%;background:linear-gradient(90deg,${props.accent},#6ee3c1);` })
            ])
          ]);
        })
      );
    };
  }
});

export const DashboardView = defineComponent({
  name: "DashboardView",
  setup() {
    const loading = ref(false);
    const error = ref("");
    const overview = ref<DashboardOverview | null>(null);

    const load = async () => {
      loading.value = true;
      error.value = "";
      try {
        overview.value = await fetchDashboardOverview();
      } catch {
        error.value = "Failed to load dashboard data. Check login token and backend service.";
      } finally {
        loading.value = false;
      }
    };

    onMounted(load);

    const num = (value: number): string => value.toLocaleString();
    const compact = (value: number): string => new Intl.NumberFormat("en-US", { notation: "compact", maximumFractionDigits: 2 }).format(value);
    const pct = (value: number): string => `${value.toFixed(2)}%`;
    const money = (value: number): string => `$${value.toLocaleString("en-US", { maximumFractionDigits: 2 })}`;

    return () => {
      if (!overview.value) {
        return h("div", { style: "padding:8px 0;" }, [
          h("h2", { style: "color:#eef5fa;margin:0 0 12px;" }, "Model Ops Dashboard"),
          loading.value ? h("p", { style: "color:#9bb4c5;" }, "Loading...") : null,
          error.value ? h("p", { style: "color:#ff7a7a;" }, error.value) : null,
          h("button", { onClick: load, disabled: loading.value, style: "padding:8px 12px;border-radius:8px;border:1px solid #35576a;background:#123245;color:#dbeaf2;cursor:pointer;" }, "Retry")
        ]);
      }

      const o = overview.value;

      return h("section", { style: "display:flex;flex-direction:column;gap:14px;padding:4px 0 20px;" }, [
        h("div", { style: "display:flex;justify-content:space-between;align-items:center;gap:10px;flex-wrap:wrap;" }, [
          h("div", [
            h("h2", { style: "margin:0;color:#eff7fc;font-size:22px;" }, "Model Ops Dashboard"),
            h("div", { style: "color:#95afc2;font-size:12px;margin-top:6px;" }, `${o.range} | Updated ${new Date(o.updated_at).toLocaleString("zh-CN")}`)
          ]),
          h("button", { onClick: load, disabled: loading.value, style: "padding:8px 12px;border-radius:8px;border:1px solid #35576a;background:#123245;color:#dbeaf2;cursor:pointer;" }, loading.value ? "Refreshing..." : "Refresh")
        ]),
        error.value ? h("div", { style: "padding:10px 12px;border-radius:8px;background:#4a1f2a;border:1px solid #a4475f;color:#ffc2d0;" }, error.value) : null,
        h("div", { style: "display:grid;grid-template-columns:repeat(auto-fit,minmax(220px,1fr));gap:12px;" }, [
          h(MetricCard, { title: "Total Tokens", value: compact(o.token_usage.total), sub: `Input ${compact(o.token_usage.input)} | Output ${compact(o.token_usage.output)} | Cached ${compact(o.token_usage.cached)}` }),
          h(MetricCard, { title: "Total Requests", value: num(o.request_stats.total), sub: `Success ${num(o.request_stats.success)} | Failed ${num(o.request_stats.failed)}` }),
          h(MetricCard, { title: "Average RPM", value: o.performance.avg_rpm.toFixed(2), sub: `24h trend +${o.request_stats.change_pct.toFixed(1)}%` }),
          h(MetricCard, { title: "Average TPM", value: compact(o.performance.avg_tpm), sub: `Token change +${o.token_usage.change_pct.toFixed(1)}%` }),
          h(MetricCard, { title: "Average Latency", value: `${o.performance.avg_latency_ms} ms`, sub: `P95 ${o.performance.p95_latency_ms} ms` }),
          h(MetricCard, { title: "Availability", value: pct(o.health.success_rate_pct), sub: `Error ${pct(o.health.error_rate_pct)} | Cache hit ${pct(o.health.cache_hit_rate_pct)}` }),
          h(MetricCard, { title: "Cost", value: money(o.cost.today_usd), sub: `Month ${money(o.cost.month_usd)} | Budget used ${pct(o.cost.budget_usage_pct)}` }),
          h(MetricCard, { title: "Active API Keys", value: num(o.health.active_api_keys), sub: "Keys active in last 24 hours" })
        ]),
        h("div", { style: "display:grid;grid-template-columns:repeat(auto-fit,minmax(300px,1fr));gap:12px;" }, [
          h("div", [
            h("h3", { style: "margin:0 0 8px;color:#e9f2f8;font-size:16px;" }, "Provider Share"),
            h(RatioList, { data: o.providers, accent: "#fca43c" })
          ]),
          h("div", [
            h("h3", { style: "margin:0 0 8px;color:#e9f2f8;font-size:16px;" }, "Model Share"),
            h(RatioList, { data: o.models, accent: "#37d4a9" })
          ])
        ]),
        h("div", { style: "display:grid;grid-template-columns:repeat(auto-fit,minmax(300px,1fr));gap:12px;" }, [
          h("div", { style: `${panelStyle} display:flex;flex-direction:column;gap:10px;` }, [
            h("h3", { style: "margin:0;color:#eaf5fb;font-size:16px;" }, "24h Request and Token Load"),
            ...o.traffic_24h.map((item) =>
              h("div", { style: "display:grid;grid-template-columns:80px 1fr 110px;align-items:center;gap:12px;" }, [
                h("span", { style: "font-size:12px;color:#9ab2c3;" }, item.hour),
                h("div", { style: "height:10px;background:#1a313f;border-radius:999px;overflow:hidden;" }, [
                  h("div", { style: `height:100%;width:${Math.max(6, (item.requests / 900) * 100)}%;background:linear-gradient(90deg,#4ec9ff,#35d3a5);` })
                ]),
                h("span", { style: "font-size:12px;color:#ccdeea;text-align:right;" }, `${num(item.requests)} | ${compact(item.tokens)}`)
              ])
            )
          ]),
          h("div", { style: `${panelStyle} display:flex;flex-direction:column;gap:10px;` }, [
            h("h3", { style: "margin:0;color:#eaf5fb;font-size:16px;" }, "Alerts and Notes"),
            ...(o.alerts.length
              ? o.alerts.map((alert) => h("div", { style: "padding:10px;border-radius:8px;background:#3d2023;border:1px solid #86424b;color:#ffc6cc;font-size:12px;line-height:1.4;" }, alert))
              : [h("div", { style: "font-size:12px;color:#9bb2c0;" }, "No active alerts.")]),
            h("div", { style: "padding:10px;border-radius:8px;background:#153242;border:1px solid #2f5a6e;color:#b5d7e8;font-size:12px;line-height:1.4;" }, "Recommended: monitor high-cost models and high-latency windows, then tune routing, rate limits, and cache policy.")
          ])
        ])
      ]);
    };
  }
});
