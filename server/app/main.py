from fastapi import FastAPI

from app.api.admin.router import router as admin_router
from app.api.client.router import router as client_router
from app.core.config import settings

app = FastAPI(title=settings.app_name)
app.include_router(admin_router, prefix="/api/v1/admin", tags=["admin"])
app.include_router(client_router, prefix="/api/v1/client", tags=["client"])


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}
