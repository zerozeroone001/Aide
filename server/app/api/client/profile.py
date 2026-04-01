from fastapi import APIRouter, Depends

from app.api.deps import require_client_scope

router = APIRouter()


@router.get("/me")
def me(_: None = Depends(require_client_scope)) -> dict:
    return {"id": 1001, "nickname": "demo-client"}
