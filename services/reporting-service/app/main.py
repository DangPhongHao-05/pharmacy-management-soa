from collections.abc import AsyncIterator
from contextlib import asynccontextmanager

import httpx
from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from app.clients.base import UpstreamServiceError
from app.config import Settings, get_settings
from app.routers import health, reports


def create_app(settings: Settings | None = None) -> FastAPI:
    app_settings = settings or get_settings()

    @asynccontextmanager
    async def lifespan(app: FastAPI) -> AsyncIterator[None]:
        app.state.settings = app_settings
        async with httpx.AsyncClient(
            timeout=app_settings.request_timeout_seconds,
        ) as http_client:
            app.state.http_client = http_client
            yield

    app = FastAPI(
        title="Pharmacy Management Reporting Service",
        version="1.0.0",
        lifespan=lifespan,
    )
    app.state.settings = app_settings

    app.add_middleware(
        CORSMiddleware,
        allow_origins=["*"],
        allow_credentials=False,
        allow_methods=["*"],
        allow_headers=["*"],
    )

    @app.exception_handler(UpstreamServiceError)
    async def upstream_error_handler(
        _request: Request,
        exc: UpstreamServiceError,
    ) -> JSONResponse:
        return JSONResponse(
            status_code=exc.status_code,
            content={
                "detail": exc.detail,
                "upstream": exc.service_name,
            },
        )

    app.include_router(health.router)
    app.include_router(reports.router)

    return app


app = create_app()
