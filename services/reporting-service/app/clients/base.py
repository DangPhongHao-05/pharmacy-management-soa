from collections.abc import Mapping
from typing import Any

import httpx

from app.config import Settings

FORWARDED_HEADERS = ("authorization", "x-user-id", "x-username", "x-role", "x-user-role")


class UpstreamServiceError(Exception):
    def __init__(
        self,
        service_name: str,
        status_code: int,
        detail: str,
    ) -> None:
        super().__init__(detail)
        self.service_name = service_name
        self.status_code = status_code
        self.detail = detail


def extract_forward_headers(
    request_headers: Mapping[str, str],
    settings: Settings,
) -> dict[str, str]:
    headers: dict[str, str] = {}
    lower_map = {k.lower(): v for k, v in request_headers.items()}

    for key in FORWARDED_HEADERS:
        value = lower_map.get(key)
        if value:
            canonical = "-".join(part.capitalize() for part in key.split("-"))
            headers[canonical] = value

    has_auth = "Authorization" in headers
    has_user_id = "X-User-Id" in headers
    if not has_auth and not has_user_id and settings.allow_dev_user_fallback:
        headers["X-User-Id"] = str(settings.dev_user_id)

    return headers


async def request_json(
    client: httpx.AsyncClient,
    service_name: str,
    url: str,
    *,
    headers: dict[str, str] | None = None,
    params: dict[str, Any] | None = None,
) -> Any:
    try:
        response = await client.get(url, headers=headers, params=params)
    except httpx.TimeoutException as exc:
        raise UpstreamServiceError(
            service_name=service_name,
            status_code=504,
            detail=f"{service_name} timed out while calling {url}.",
        ) from exc
    except httpx.RequestError as exc:
        raise UpstreamServiceError(
            service_name=service_name,
            status_code=502,
            detail=f"Cannot connect to {service_name}: {exc}",
        ) from exc

    if response.status_code >= 400:
        raise UpstreamServiceError(
            service_name=service_name,
            status_code=502,
            detail=(
                f"{service_name} returned HTTP {response.status_code} "
                f"for {url}."
            ),
        )

    try:
        return response.json()
    except ValueError as exc:
        raise UpstreamServiceError(
            service_name=service_name,
            status_code=502,
            detail=f"{service_name} returned invalid JSON for {url}.",
        ) from exc
