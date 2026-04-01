import { http } from "./http";

export interface DashboardOverview {
  range: string;
  updated_at: string;
  token_usage: {
    total: number;
    input: number;
    output: number;
    cached: number;
    change_pct: number;
  };
  request_stats: {
    total: number;
    success: number;
    failed: number;
    change_pct: number;
  };
  performance: {
    avg_rpm: number;
    avg_tpm: number;
    avg_latency_ms: number;
    p95_latency_ms: number;
  };
  cost: {
    today_usd: number;
    month_usd: number;
    budget_usage_pct: number;
  };
  health: {
    success_rate_pct: number;
    error_rate_pct: number;
    cache_hit_rate_pct: number;
    active_api_keys: number;
  };
  providers: Array<{
    name: string;
    requests: number;
  }>;
  models: Array<{
    name: string;
    requests: number;
  }>;
  traffic_24h: Array<{
    hour: string;
    requests: number;
    tokens: number;
  }>;
  alerts: string[];
}

export async function fetchDashboardOverview(): Promise<DashboardOverview> {
  const resp = await http.get("/api/v1/admin/dashboard/overview", { headers: { "X-Scope": "admin" } });
  return resp.data as DashboardOverview;
}
