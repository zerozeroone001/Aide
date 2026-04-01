from pydantic import BaseModel


class AdminUserOut(BaseModel):
    id: int
    username: str
