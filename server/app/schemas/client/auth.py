from pydantic import BaseModel


class ClientLoginRequest(BaseModel):
    username: str
    password: str
