from pydantic_settings import BaseSettings, SettingsConfigDict
class Settings(BaseSettings):
    supabase_url: str
    supabase_jwt_audience: str = "authenticated"
    frontend_origins: str = "http://localhost:3000"
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")
settings = Settings()
