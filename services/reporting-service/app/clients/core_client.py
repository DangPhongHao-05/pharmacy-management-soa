from typing import Any

import httpx

from app.clients.base import UpstreamServiceError, request_json


class CoreClient:
    def __init__(self, client: httpx.AsyncClient, base_url: str) -> None:
        self._client = client
        self._base_url = base_url.rstrip("/")

    async def _get_list(
        self,
        path: str,
        *,
        headers: dict[str, str] | None = None,
        params: dict[str, Any] | None = None,
    ) -> list[dict[str, Any]]:
        url = f"{self._base_url}{path}"
        data = await request_json(
            self._client,
            "core-service",
            url,
            headers=headers,
            params=params,
        )
        if not isinstance(data, list):
            raise UpstreamServiceError(
                service_name="core-service",
                status_code=502,
                detail=f"Expected JSON array from core-service for {path}.",
            )
        return data

    async def get_stocks(
        self,
        headers: dict[str, str] | None = None,
    ) -> list[dict[str, Any]]:
        return await self._get_list("/api/core/inventory/stocks", headers=headers)

    async def get_expiring_alerts(
        self,
        headers: dict[str, str] | None = None,
        days: int = 90,
    ) -> list[dict[str, Any]]:
        return await self._get_list(
            "/api/core/inventory/alerts/expiring",
            headers=headers,
            params={"days": days},
        )

    async def get_low_stock_alerts(
        self,
        headers: dict[str, str] | None = None,
        threshold: int = 50,
    ) -> list[dict[str, Any]]:
        return await self._get_list(
            "/api/core/inventory/alerts/low-stock",
            headers=headers,
            params={"threshold": threshold},
        )

    async def get_import_receipts(
        self,
        headers: dict[str, str] | None = None,
        status: str | None = None,
    ) -> list[dict[str, Any]]:
        params = {"status": status} if status else None
        return await self._get_list(
            "/api/core/import-receipts",
            headers=headers,
            params=params,
        )

    async def get_suppliers(
        self,
        headers: dict[str, str] | None = None,
    ) -> list[dict[str, Any]]:
        return await self._get_list("/api/core/Supplier", headers=headers)

    async def get_stock_movements(
        self,
        headers: dict[str, str] | None = None,
        *,
        movement_type: str | None = None,
        from_date: str | None = None,
        to_date: str | None = None,
    ) -> list[dict[str, Any]]:
        params: dict[str, Any] = {}
        if movement_type:
            params["movementType"] = movement_type
        if from_date:
            params["fromDate"] = from_date
        if to_date:
            params["toDate"] = to_date
        return await self._get_list(
            "/api/core/inventory/movements",
            headers=headers,
            params=params or None,
        )
