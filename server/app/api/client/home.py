from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, Depends

from app.api.deps import require_client_scope

router = APIRouter()


@router.get("")
def home(_: None = Depends(require_client_scope)) -> dict:
    return {"message": "client home"}


@router.get("/dashboard-stats")
def dashboard_stats(_: None = Depends(require_client_scope)) -> dict:
    now = datetime.now(timezone.utc)
    request_total = 14_800
    request_success = 14_638
    request_failed = request_total - request_success

    token_total = 196_560_000
    token_input = 132_800_000
    token_output = 63_760_000

    return {
        "range": "24h",
        "updated_at": now.isoformat(),
        "token_usage": {
            "total": token_total,
            "input": token_input,
            "output": token_output,
            "change_pct_24h": 12.8,
        },
        "request_stats": {
            "total": request_total,
            "success": request_success,
            "failed": request_failed,
            "change_pct_24h": 9.4,
            "success_rate_pct": round((request_success / request_total) * 100, 2),
        },
        "performance": {
            "avg_rpm": round(request_total / timedelta(days=1).total_seconds() * 60, 2),
            "avg_tpm": round(token_total / timedelta(days=1).total_seconds() * 60, 2),
        },
    }
