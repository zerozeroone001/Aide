from fastapi import APIRouter
from pydantic import BaseModel

from app.core.security import create_access_token

router = APIRouter()


class ClientLoginRequest(BaseModel):
    username: str
    password: str


@router.post("/login")
def client_login(payload: ClientLoginRequest) -> dict[str, str]:
    token = create_access_token(subject=payload.username, scope="client")
    return {"access_token": token, "token_type": "bearer"}
