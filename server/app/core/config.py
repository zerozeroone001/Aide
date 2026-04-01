from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    app_name: str = "Aide API"
    env: str = "dev"
    host: str = "0.0.0.0"
    port: int = 8000
    mysql_url: str = "mysql+pymysql://aide:aide@127.0.0.1:3306/aide"
    redis_url: str = "redis://127.0.0.1:6379/0"
    jwt_secret: str = "change_me"
    jwt_algorithm: str = "HS256"
    model_config = SettingsConfigDict(env_file=".env", case_sensitive=False)


settings = Settings()
