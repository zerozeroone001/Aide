from pydantic import BaseModel


class ClientProfileOut(BaseModel):
    id: int
    nickname: str
