from functools import lru_cache
from zoneinfo import ZoneInfo

from pydantic import Field
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    port: int = Field(default=8400, alias="SOA_PHARMACY_MANAGEMENT_REPORT_PORT")
    host: str = Field(default="0.0.0.0", alias="SOA_PHARMACY_MANAGEMENT_REPORT_HOST")
    core_service_url: str = Field(
        default="http://localhost:8200",
        alias="SOA_PHARMACY_MANAGEMENT_REPORT_CORE_SERVICE_URL",
    )
    sales_service_url: str = Field(
        default="http://localhost:8300",
        alias="SOA_PHARMACY_MANAGEMENT_REPORT_SALES_SERVICE_URL",
    )
    request_timeout_seconds: float = Field(
        default=10.0,
        alias="REPORT_REQUEST_TIMEOUT_SECONDS",
    )
    timezone: str = Field(default="Asia/Ho_Chi_Minh", alias="REPORT_TIMEZONE")
    max_sales_pages: int = Field(default=20, alias="REPORT_MAX_SALES_PAGES")
    max_detail_sales: int = Field(default=200, alias="REPORT_MAX_DETAIL_SALES")
    detail_concurrency: int = Field(default=10, alias="REPORT_DETAIL_CONCURRENCY")
    allow_dev_user_fallback: bool = Field(
        default=True,
        alias="REPORT_ALLOW_DEV_USER_FALLBACK",
    )
    dev_user_id: str = Field(default="1", alias="REPORT_DEV_USER_ID")

    @property
    def tzinfo(self) -> ZoneInfo:
        return ZoneInfo(self.timezone)


@lru_cache
def get_settings() -> Settings:
    return Settings()
