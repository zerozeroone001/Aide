from fastapi import APIRouter, Depends

from app.api.deps import require_admin_scope

router = APIRouter()


@router.get("")
def list_users(_: None = Depends(require_admin_scope)) -> list[dict]:
    return [{"id": 1, "username": "admin"}]
