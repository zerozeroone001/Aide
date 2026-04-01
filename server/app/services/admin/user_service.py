from app.repositories.user_repo import UserRepository


def list_admin_users() -> list[dict]:
    return UserRepository().list_users()
