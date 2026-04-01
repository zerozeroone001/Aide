class RoleRepository:
    def list_roles(self) -> list[dict]:
        return [{"id": 1, "code": "admin", "name": "Administrator"}]
