from fastapi import APIRouter, Depends

from app.api.deps import require_admin_scope

router = APIRouter()


@router.get("/overview")
def overview(_: None = Depends(require_admin_scope)) -> dict:
    providers = [
        {"name": "OpenAI", "requests": 6800},
        {"name": "Claude", "requests": 2400},
        {"name": "Gemini", "requests": 1900},
        {"name": "Grok", "requests": 1600},
        {"name": "DeepSeek", "requests": 1200},
        {"name": "Qwen", "requests": 900},
    ]
    models = [
        {"name": "gpt-5.4", "requests": 3600},
        {"name": "grok-4.1-thinking", "requests": 1700},
        {"name": "grok-imagine-1.0", "requests": 900},
        {"name": "gemini-3.1-pro", "requests": 1900},
        {"name": "claude-3.7-sonnet", "requests": 2200},
        {"name": "deepseek-v3", "requests": 1000},
        {"name": "qwen-max", "requests": 700},
        {"name": "qwen-vl-plus", "requests": 700},
    ]

    requests_total = sum(item["requests"] for item in providers)
    rpm_avg = round(requests_total / 1440, 2)
    tpm_avg = 136_500

    return {
        "range": "Last 24h",
        "updated_at": "2026-03-25T18:20:00+08:00",
        "token_usage": {
            "total": 196_560_000,
            "input": 132_800_000,
            "output": 63_760_000,
            "cached": 17_100_000,
            "change_pct": 12.8,
        },
        "request_stats": {
            "total": requests_total,
            "success": 14638,
            "failed": 162,
            "change_pct": 9.4,
        },
        "performance": {
            "avg_rpm": rpm_avg,
            "avg_tpm": tpm_avg,
            "avg_latency_ms": 842,
            "p95_latency_ms": 1820,
        },
        "cost": {
            "today_usd": 1239.42,
            "month_usd": 25843.71,
            "budget_usage_pct": 64.1,
        },
        "health": {
            "success_rate_pct": 98.91,
            "error_rate_pct": 1.09,
            "cache_hit_rate_pct": 35.4,
            "active_api_keys": 27,
        },
        "providers": providers,
        "models": models,
        "traffic_24h": [
            {"hour": "00:00", "requests": 420, "tokens": 4_300_000},
            {"hour": "04:00", "requests": 390, "tokens": 3_700_000},
            {"hour": "08:00", "requests": 690, "tokens": 8_900_000},
            {"hour": "12:00", "requests": 820, "tokens": 10_400_000},
            {"hour": "16:00", "requests": 770, "tokens": 9_300_000},
            {"hour": "20:00", "requests": 760, "tokens": 8_700_000},
        ],
        "alerts": [
            "grok-imagine-1.0 timeout rate exceeded 3% in the last hour.",
            "OpenAI region-us-east nearing RPM threshold (89%).",
        ],
    }
