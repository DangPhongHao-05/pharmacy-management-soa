import { ACCESS_TOKEN, REFRESH_TOKEN } from "../../constants/StorageKey";
import type { ResponseDTO } from "../../dto/ResponseDTO";
import type { SignInResponse } from "../../features/auth/types/AuthType";
import { HttpError } from "./HttpError";
import { HttpMethod } from "./HttpMethod";

type QueryParams = Record<string, string | number | boolean | null | undefined>;

export interface RequestOptions extends Omit<RequestInit, "body" | "method"> {
  params?: QueryParams;
  body?: unknown;
  skipAuth?: boolean;
  _retry?: boolean;
}

type RefreshOutcome = "refreshed" | "invalid" | "network_error";

const AUTH_REFRESH_PATH = "/api/auth/refresh";
const PUBLIC_AUTH_PATHS = [
  "/api/auth/signin",
  "/api/auth/signup",
  AUTH_REFRESH_PATH,
  "/api/auth/2fa/verify-signin",
  "/api/auth/2fa/resend-signin",
  "/api/auth/google/",
  "/api/auth/mezon/",
];
const LOGIN_PAGE_URL = "/signin";
const REFRESH_LOCK_NAME = "pharmacy_auth_refresh";
const ACCESS_TOKEN_EXPIRY_BUFFER_MS = 30_000;

const BASE_URL = import.meta.env.VITE_API_URL ?? "";

function isPublicAuthPath(path: string): boolean {
  const normalized = path.startsWith("/") ? path : `/${path}`;
  return PUBLIC_AUTH_PATHS.some((prefix) =>
    prefix.endsWith("/")
      ? normalized.startsWith(prefix)
      : normalized === prefix || normalized.startsWith(`${prefix}?`)
  );
}

function isJwtExpiredOrExpiringSoon(
  token: string,
  bufferMs: number = ACCESS_TOKEN_EXPIRY_BUFFER_MS
): boolean {
  try {
    const parts = token.split(".");
    if (parts.length !== 3) return true;
    const base64 = parts[1].replace(/-/g, "+").replace(/_/g, "/");
    const padded = base64.padEnd(Math.ceil(base64.length / 4) * 4, "=");
    const payload = JSON.parse(atob(padded)) as { exp?: unknown };
    if (typeof payload.exp !== "number") return true;
    return Date.now() >= payload.exp * 1000 - bufferMs;
  } catch {
    return true;
  }
}

async function withRefreshLock<T>(fn: () => Promise<T>): Promise<T> {
  if (typeof navigator !== "undefined" && navigator.locks?.request) {
    return navigator.locks.request(REFRESH_LOCK_NAME, fn);
  }
  return fn();
}

export class HttpService {
  private static refreshPromise: Promise<RefreshOutcome> | null = null;

  private static async performRefresh(sentAccessToken?: string | null): Promise<RefreshOutcome> {
    const initialRefreshToken = localStorage.getItem(REFRESH_TOKEN);
    if (!initialRefreshToken) {
      return "invalid";
    }

    return withRefreshLock(async () => {
      const latestRefreshToken = localStorage.getItem(REFRESH_TOKEN);
      const latestAccessToken = localStorage.getItem(ACCESS_TOKEN);

      if (!latestRefreshToken) {
        return "invalid";
      }

      // Another request/tab already rotated the tokens while we waited or while in flight.
      const accessChanged = Boolean(
        sentAccessToken && latestAccessToken && latestAccessToken !== sentAccessToken
      );
      const refreshChanged = latestRefreshToken !== initialRefreshToken;
      if (
        (accessChanged || refreshChanged) &&
        latestAccessToken &&
        !isJwtExpiredOrExpiringSoon(latestAccessToken, 5_000)
      ) {
        return "refreshed";
      }

      try {
        const response = await this.request<ResponseDTO<SignInResponse>>(
          HttpMethod.POST,
          AUTH_REFRESH_PATH,
          {
            skipAuth: true,
            headers: {
              "X-Refresh-Token": latestRefreshToken,
            },
          }
        );
        if (!response.success || !response.data?.access_token) {
          return "invalid";
        }

        localStorage.setItem(ACCESS_TOKEN, response.data.access_token);
        if (response.data.refresh_token) {
          localStorage.setItem(REFRESH_TOKEN, response.data.refresh_token);
        }
        return "refreshed";
      } catch (err: unknown) {
        if (err instanceof HttpError) {
          if (err.status === 400 || err.status === 401 || err.status === 403) {
            return "invalid";
          }
          return "network_error";
        }
        return "network_error";
      }
    });
  }

  private static async ensureRefreshed(sentAccessToken?: string | null): Promise<RefreshOutcome> {
    if (!this.refreshPromise) {
      this.refreshPromise = this.performRefresh(sentAccessToken).finally(() => {
        this.refreshPromise = null;
      });
    }
    return this.refreshPromise;
  }

  public static forceLogout(): void {
    localStorage.removeItem(ACCESS_TOKEN);
    localStorage.removeItem(REFRESH_TOKEN);

    window.dispatchEvent(new Event("auth:logout"));

    if (window.location.pathname !== LOGIN_PAGE_URL) {
      window.location.href = LOGIN_PAGE_URL;
    }
  }

  private static buildURL(path: string): URL {
    return new URL(
      `${BASE_URL.replace(/\/+$/, "")}/${path.replace(/^\/+/, "")}`,
      window.location.origin
    );
  }

  private static addQueryParams(
    url: URL,
    params: QueryParams | undefined
  ): URL {
    if (params) {
      Object.entries(params).forEach(([key, value]) => {
        if (value !== null && value !== undefined) {
          url.searchParams.set(key, String(value));
        }
      });
    }
    return url;
  }

  private static async request<T>(
    method: string,
    path: string,
    options: RequestOptions = {}
  ): Promise<T> {
    const { params, body, headers, skipAuth, _retry, ...init } = options;
    const isAuthPublic = Boolean(skipAuth) || isPublicAuthPath(path);

    if (!isAuthPublic && !_retry) {
      const currentAccess = localStorage.getItem(ACCESS_TOKEN);
      const currentRefresh = localStorage.getItem(REFRESH_TOKEN);
      if (
        currentRefresh &&
        (!currentAccess || isJwtExpiredOrExpiringSoon(currentAccess))
      ) {
        const outcome = await this.ensureRefreshed();
        if (outcome === "invalid") {
          this.forceLogout();
          throw new HttpError(
            401,
            "Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại.",
            null
          );
        }
      }
    }

    let url = this.buildURL(path);
    url = this.addQueryParams(url, params);

    const requestHeaders = new Headers(headers);

    let sentAccessToken: string | null = null;
    if (!isAuthPublic) {
      sentAccessToken = localStorage.getItem(ACCESS_TOKEN);
      if (sentAccessToken) {
        requestHeaders.set("Authorization", `Bearer ${sentAccessToken}`);
      }
    }

    let requestBody: BodyInit | undefined;

    if (body !== undefined && body !== null) {
      if (
        body instanceof FormData ||
        body instanceof Blob ||
        typeof body === "string"
      ) {
        requestBody = body;
      } else {
        requestHeaders.set("Content-Type", "application/json");
        requestBody = JSON.stringify(body);
      }
    }

    const response = await fetch(url, {
      ...init,
      method,
      headers: requestHeaders,
      body: requestBody,
    });

    if (response.status === 401 && !isAuthPublic) {
      if (_retry) {
        this.forceLogout();
      } else {
        const outcome = await this.ensureRefreshed(sentAccessToken);

        if (outcome === "refreshed") {
          return this.request<T>(method, path, {
            ...options,
            _retry: true,
          });
        }

        if (outcome === "invalid") {
          this.forceLogout();
        }
      }
    }

    const contentType = response.headers.get("content-type") ?? "";

    let data: unknown = null;

    if (response.status !== 204) {
      if (contentType.includes("application/json")) {
        const rawText = await response.text();
        if (rawText) {
          try {
            data = JSON.parse(rawText);
          } catch {
            if (!response.ok) {
              throw new HttpError(
                response.status,
                `HTTP ${response.status}: ${response.statusText}`,
                rawText
              );
            }
            throw new HttpError(
              response.status,
              "Invalid JSON response from server",
              rawText
            );
          }
        }
      } else {
        data = await response.text();
      }
    }

    if (!response.ok) {
      const hasMessage =
        typeof data === "object" &&
        data !== null &&
        "message" in data &&
        typeof (data as Record<string, unknown>).message === "string";

      const message = hasMessage
        ? ((data as Record<string, unknown>).message as string)
        : `HTTP ${response.status}: ${response.statusText}`;

      throw new HttpError(response.status, message, data);
    }

    return data as T;
  }

	static get<T>(
		path: string,
		options?: Omit<RequestOptions, "body">,
	): Promise<T> {
		return this.request<T>(HttpMethod.GET, path, options);
	}

	static post<T>(
		path: string,
		body?: unknown,
		options?: Omit<RequestOptions, "body">,
	): Promise<T> {
		return this.request<T>(HttpMethod.POST, path, {
			...options,
			body,
		});
	}

	static put<T>(
		path: string,
		body?: unknown,
		options?: Omit<RequestOptions, "body">,
	): Promise<T> {
		return this.request<T>(HttpMethod.PUT, path, {
			...options,
			body,
		});
	}

	static patch<T>(
		path: string,
		body?: unknown,
		options?: Omit<RequestOptions, "body">,
	): Promise<T> {
		return this.request<T>(HttpMethod.PATCH, path, {
			...options,
			body,
		});
	}

	static delete<T>(
		path: string,
		options?: Omit<RequestOptions, "body">,
	): Promise<T> {
		return this.request<T>(HttpMethod.DELETE, path, options);
	}
}
