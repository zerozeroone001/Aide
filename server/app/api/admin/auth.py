from fastapi import APIRouter
from pydantic import BaseModel

from app.core.security import create_access_token

router = APIRouter()


class AdminLoginRequest(BaseModel):
    username: str
    password: str


@router.post("/login")
def admin_login(payload: AdminLoginRequest) -> dict[str, str]:
    token = create_access_token(subject=payload.username, scope="admin")
    return {"access_token": token, "token_type": "bearer"}
