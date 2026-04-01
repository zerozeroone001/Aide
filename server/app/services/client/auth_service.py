from app.core.security import create_access_token


def login_client(username: str) -> str:
    return create_access_token(subject=username, scope="client")
