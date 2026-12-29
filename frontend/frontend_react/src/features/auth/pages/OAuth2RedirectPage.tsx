import { useEffect, useState, useRef } from "react";
import { useSearchParams, useNavigate } from "react-router";
import { UICard } from "@/components/lg";
import { useAuth } from "../context/AuthContext";
import { AuthApi } from "../api/AuthApi";
import { HttpError } from "../../../services/http/HttpError";
import { Button, Icon, Spinner } from "../../../components/ui";

function OAuth2RedirectPage() {
  const [searchParams] = useSearchParams();
  const navigate = useNavigate();
  const { loginWithTokens } = useAuth();

  const authCode = searchParams.get("authorization-code");
  const provider = searchParams.get("provider") || "google";
  const errorParam = searchParams.get("error-message");

  const initialError = errorParam
    ? decodeURIComponent(errorParam)
    : !authCode
    ? "Mã xác thực OAuth không hợp lệ hoặc đã hết hạn."
    : null;

  const [errorMessage, setErrorMessage] = useState<string | null>(initialError);
  const [isProcessing, setIsProcessing] = useState<boolean>(!initialError);

  const hasExecutedRef = useRef<boolean>(false);

  useEffect(() => {
    if (initialError || !authCode || hasExecutedRef.current) return;
    hasExecutedRef.current = true;

    const exchangeCode = async () => {
      try {
        const response = await AuthApi.exchangeOAuth(provider, {
          oauth_authorization_code: authCode,
        });

        if (
          response.success &&
          response.data?.access_token &&
          response.data?.refresh_token
        ) {
          await loginWithTokens(
            response.data.access_token,
            response.data.refresh_token
          );
          navigate("/", { replace: true });
        } else {
          setErrorMessage(
            response.message || "Xác thực tài khoản Google thất bại."
          );
          setIsProcessing(false);
        }
      } catch (err: unknown) {
        setIsProcessing(false);
        if (err instanceof HttpError || err instanceof Error) {
          setErrorMessage(err.message);
        } else {
          setErrorMessage(
            "Đã có lỗi xảy ra khi hoàn tất đăng nhập với Google."
          );
        }
      }
    };

    exchangeCode();
  }, [authCode, initialError, loginWithTokens, navigate, provider]);

  return (
    <main
      className="lg-root flex min-h-dvh flex-col items-center justify-center bg-canvas-subtle px-4 py-12 text-ink sm:px-6"
      data-density="product"
    >
      <UICard className="w-full max-w-md rounded-ui-window p-7 text-center shadow-elev-2 sm:p-8">
        <h1 className="text-ui-title-2 text-ink">
          {isProcessing
            ? "Đang xử lý đăng nhập Google…"
            : "Đăng nhập Google không thành công"}
        </h1>
        {isProcessing ? (
          <div className="space-y-4 py-4">
            <div className="inline-flex size-12 items-center justify-center rounded-pill bg-ink/[0.05] text-accent-strong">
              <Spinner size="lg" />
            </div>
            <p className="text-ui-callout leading-relaxed text-ink-2">
              Vui lòng đợi trong giây lát, hệ thống đang đồng bộ và xác thực thông tin tài khoản của bạn.
            </p>
          </div>
        ) : (
          <div className="space-y-5 py-2">
            <div className="inline-flex size-12 items-center justify-center rounded-pill bg-danger/[0.12] text-danger-text">
              <Icon name="error" size={24} />
            </div>
            <p className="rounded-ui-control bg-danger/[0.12] p-3 text-ui-callout text-danger-text">
              {errorMessage}
            </p>

            <div className="flex flex-col gap-2.5 pt-1">
              <Button
                variant="filled"
                size="lg"
                icon="login"
                onClick={() => navigate("/signin")}
                className="w-full"
              >
                Về trang Đăng nhập
              </Button>
              <Button
                variant="outlined"
                size="lg"
                icon="person_add"
                onClick={() => navigate("/signup")}
                className="w-full"
              >
                Về trang Đăng ký
              </Button>
            </div>
          </div>
        )}
      </UICard>

      <footer className="mt-6 text-center text-ui-subhead text-ink-3">
        Hệ thống Quản lý Nhà thuốc PharmacySOA
      </footer>
    </main>
  );
}

export default OAuth2RedirectPage;
