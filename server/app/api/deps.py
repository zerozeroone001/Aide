from fastapi import Header, HTTPException


def require_scope(scope: str, x_scope: str | None = Header(default=None)) -> None:
    if x_scope != scope:
        raise HTTPException(status_code=403, detail=f"scope '{scope}' required")


def require_admin_scope(x_scope: str | None = Header(default=None)) -> None:
    require_scope("admin", x_scope)


def require_client_scope(x_scope: str | None = Header(default=None)) -> None:
    require_scope("client", x_scope)
