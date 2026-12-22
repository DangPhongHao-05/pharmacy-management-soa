import asyncio
from typing import Any

import httpx

from app.clients.base import UpstreamServiceError, request_json

SALES_PAGE_LIMIT = 100


class SalesClient:
    def __init__(self, client: httpx.AsyncClient, base_url: str) -> None:
        self._client = client
        self._base_url = base_url.rstrip("/")

    async def list_sales_all(
        self,
        headers: dict[str, str] | None = None,
        from_date: str | None = None,
        to_date: str | None = None,
        status: str | None = None,
        max_pages: int = 20,
    ) -> list[dict[str, Any]]:
        collected: list[dict[str, Any]] = []
        offset = 0

        for _ in range(max_pages):
            params: dict[str, Any] = {
                "limit": SALES_PAGE_LIMIT,
                "offset": offset,
            }
            if from_date:
                params["fromDate"] = from_date
            if to_date:
                params["toDate"] = to_date
            if status:
                params["status"] = status

            url = f"{self._base_url}/api/sale/sales"
            data = await request_json(
                self._client,
                "sales-service",
                url,
                headers=headers,
                params=params,
            )
            if not isinstance(data, dict):
                raise UpstreamServiceError(
                    service_name="sales-service",
                    status_code=502,
                    detail="Expected JSON object from sales-service for /api/sale/sales.",
                )

            items = data.get("items")
            if not isinstance(items, list):
                raise UpstreamServiceError(
                    service_name="sales-service",
                    status_code=502,
                    detail="Expected 'items' array from sales-service for /api/sale/sales.",
                )

            collected.extend(items)
            total = int(data.get("total", len(collected)))

            if len(items) < SALES_PAGE_LIMIT or len(collected) >= total:
                break
            offset += SALES_PAGE_LIMIT

        return collected

    async def get_sale_detail(
        self,
        headers: dict[str, str] | None,
        sale_id: int,
    ) -> dict[str, Any]:
        url = f"{self._base_url}/api/sale/sales/{sale_id}"
        data = await request_json(
            self._client,
            "sales-service",
            url,
            headers=headers,
        )
        if not isinstance(data, dict):
            raise UpstreamServiceError(
                service_name="sales-service",
                status_code=502,
                detail=f"Expected JSON object from sales-service for sale {sale_id}.",
            )
        return data

    async def get_sales_details_batch(
        self,
        headers: dict[str, str] | None,
        sale_ids: list[int],
        concurrency: int = 10,
    ) -> list[dict[str, Any]]:
        if not sale_ids:
            return []

        semaphore = asyncio.Semaphore(max(1, concurrency))

        async def _fetch(sale_id: int) -> dict[str, Any]:
            async with semaphore:
                return await self.get_sale_detail(headers, sale_id)

        return list(await asyncio.gather(*(_fetch(sid) for sid in sale_ids)))

    async def list_customers_all(
        self,
        headers: dict[str, str] | None = None,
        max_pages: int = 20,
    ) -> list[dict[str, Any]]:
        collected: list[dict[str, Any]] = []
        offset = 0

        for _ in range(max_pages):
            params: dict[str, Any] = {
                "limit": SALES_PAGE_LIMIT,
                "offset": offset,
            }
            url = f"{self._base_url}/api/sale/customers"
            data = await request_json(
                self._client,
                "sales-service",
                url,
                headers=headers,
                params=params,
            )
            if not isinstance(data, dict):
                raise UpstreamServiceError(
                    service_name="sales-service",
                    status_code=502,
                    detail="Expected JSON object from sales-service for /api/sale/customers.",
                )

            items = data.get("items")
            if not isinstance(items, list):
                raise UpstreamServiceError(
                    service_name="sales-service",
                    status_code=502,
                    detail="Expected 'items' array from sales-service for /api/sale/customers.",
                )

            collected.extend(items)
            total = int(data.get("total", len(collected)))

            if len(items) < SALES_PAGE_LIMIT or len(collected) >= total:
                break
            offset += SALES_PAGE_LIMIT

        return collected
