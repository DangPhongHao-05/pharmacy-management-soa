import { useState, type SyntheticEvent } from "react";
import { useNavigate, useLocation, Navigate, Link } from "react-router";
import { UICard } from "@/components/lg";
import { useTheme } from "../../../hooks/useTheme";
import { useAuth } from "../context/AuthContext";
import { tokenStorage } from "../../../utils/TokenStorage";
import { HttpError } from "../../../services/http/HttpError";
import { GoogleSignInButton } from "../components/GoogleSignInButton";
import { Button, IconButton, Icon, TextField, Divider } from "../../../components/ui";

interface LocationState {
  from?: {
    pathname?: string;
  };
  registered?: boolean;
  prefillUsername?: string;
}

interface FieldErrors {
  username?: string;
  password?: string;
}

const CAPABILITY_HIGHLIGHTS = [
  {
    icon: "domain",
    title: "Quản lý nhà thuốc tập trung",
    desc: "Đồng bộ kho thuốc, đơn hàng, khách hàng và báo cáo doanh thu trên một nền tảng SOA.",
  },
  {
    icon: "shield_person",
    title: "Phân quyền theo vai trò minh bạch",
    desc: "Kiểm soát chặt chẽ quyền hạn Quản lý (MANAGER) và Nhân viên (STAFF) qua JWT & Gateway.",
  },
  {
    icon: "how_to_reg",
    title: "Xác thực đa phương thức an toàn",
    desc: "Hỗ trợ đăng nhập nội bộ, Google/Mezon OAuth2, xác thực email OTP và làm mới phiên tự động.",
  },
];

function SignInPage() {
  const location = useLocation();
  const state = location.state as LocationState | null;
  const { isDark, toggleTheme } = useTheme();

  const [username, setUsername] = useState(state?.prefillUsername || "");
  const [password, setPassword] = useState("");
  const [showPassword, setShowPassword] = useState(false);
  const [generalError, setGeneralError] = useState("");
  const [fieldErrors, setFieldErrors] = useState<FieldErrors>({});
  const [loading, setLoading] = useState(false);
  const [isSuccess, setIsSuccess] = useState(false);
  const [successMessage] = useState(
    state?.registered
      ? "Đăng ký tài khoản thành công! Vui lòng đăng nhập để tiếp tục."
      : ""
  );

  const { signin } = useAuth();
  const navigate = useNavigate();

  if (tokenStorage.hasTokens()) {
    return <Navigate to="/" replace />;
  }

  const from = state?.from?.pathname || "/";

  const validateForm = (): boolean => {
    const errors: FieldErrors = {};

    if (!username.trim()) {
      errors.username = "Vui lòng nhập tên đăng nhập.";
    }

    if (!password) {
      errors.password = "Vui lòng nhập mật khẩu.";
    }

    setFieldErrors(errors);
    return Object.keys(errors).length === 0;
  };

  const handleUsernameChange = (val: string): void => {
    setUsername(val);
    if (fieldErrors.username) {
      setFieldErrors((prev) => ({ ...prev, username: undefined }));
    }
    if (generalError) {
      setGeneralError("");
    }
  };

  const handlePasswordChange = (val: string): void => {
    setPassword(val);
    if (fieldErrors.password) {
      setFieldErrors((prev) => ({ ...prev, password: undefined }));
    }
    if (generalError) {
      setGeneralError("");
    }
  };

  const handleSubmit = async (
    e: SyntheticEvent<HTMLFormElement>
  ): Promise<void> => {
    e.preventDefault();
    setGeneralError("");

    if (!validateForm()) {
      return;
    }

    setLoading(true);

    try {
      await signin({ username: username.trim(), password });
      setIsSuccess(true);
      navigate(from, { replace: true });
    } catch (err: unknown) {
      setIsSuccess(false);
      if (err instanceof HttpError || err instanceof Error) {
        setGeneralError(err.message);
      } else {
        setGeneralError(
          "Đăng nhập thất bại. Vui lòng kiểm tra lại thông tin tài khoản."
        );
      }
    } finally {
      setLoading(false);
    }
  };

  return (
    <div
      className="lg-root min-h-dvh bg-canvas-subtle text-ink flex flex-col lg:grid lg:grid-cols-[minmax(0,1fr)_minmax(0,1.15fr)]"
      data-density="product"
    >
      {/* Left Brand Panel (Desktop) */}
      <aside className="hidden lg:flex flex-col justify-between border-r border-hairline bg-canvas p-10 xl:p-14">
        <div className="flex items-center gap-2.5">
          <Icon name="science" size={22} className="text-accent-strong" />
          <span className="text-ui-title-2 text-ink" translate="no">
            PharmacySOA
          </span>
        </div>

        <div className="my-auto max-w-md space-y-8 py-12">
          <div className="space-y-3">
            <h2 className="text-ui-large-title leading-tight text-ink">
              Chuẩn hóa vận hành nhà thuốc.{" "}
              <span className="text-ink-2">
                Quản lý tồn kho, bán hàng và nhân sự tập trung.
              </span>
            </h2>
            <p className="text-ui-body leading-relaxed text-ink-2">
              Không gian làm việc thống nhất cho quản lý và đội ngũ nhân viên nhà thuốc.
            </p>
          </div>

          <ul className="space-y-4">
            {CAPABILITY_HIGHLIGHTS.map((item) => (
              <li key={item.title} className="flex items-start gap-3">
                <Icon
                  name={item.icon}
                  size={20}
                  className="mt-0.5 shrink-0 text-ink-2"
                />
                <div>
                  <div className="text-ui-headline text-ink">{item.title}</div>
                  <div className="mt-0.5 text-ui-callout leading-relaxed text-ink-2">
                    {item.desc}
                  </div>
                </div>
              </li>
            ))}
          </ul>
        </div>

        <div className="text-ui-subhead text-ink-3">
          Hệ thống Quản lý Nhà thuốc PharmacySOA
        </div>
      </aside>

      {/* Right Auth Column */}
      <main className="relative flex flex-1 flex-col items-center justify-center px-4 py-10 sm:px-8">
        <div className="absolute top-4 right-4">
          <IconButton
            icon={isDark ? "sun" : "moon"}
            size="md"
            onClick={toggleTheme}
            ariaLabel={
              isDark ? "Chuyển sang giao diện sáng" : "Chuyển sang giao diện tối"
            }
          />
        </div>

        <div className="w-full max-w-[400px]">
          <UICard className="rounded-ui-window p-6 sm:p-8">
            <header className="mb-6 text-center lg:text-left">
              <div className="mb-3 inline-flex items-center gap-2 lg:hidden">
                <Icon name="science" size={22} className="text-accent-strong" />
                <span className="text-ui-title-2 text-ink" translate="no">
                  PharmacySOA
                </span>
              </div>
              <h1 className="text-ui-title-1 text-ink">Đăng nhập hệ thống</h1>
              <p className="mt-1 text-ui-callout text-ink-2">
                Truy cập không gian quản lý nhà thuốc{" "}
                <span className="font-medium text-ink" translate="no">
                  PharmacySOA
                </span>
              </p>
            </header>

            <div className="space-y-5">
              <GoogleSignInButton
                text="Đăng nhập với Google"
                disabled={loading || isSuccess}
              />

              <div className="flex items-center gap-3">
                <Divider className="flex-1" />
                <span className="shrink-0 text-ui-subhead text-ink-2">
                  hoặc dùng tài khoản
                </span>
                <Divider className="flex-1" />
              </div>

              {successMessage && !isSuccess && !generalError && (
                <div
                  role="status"
                  aria-live="polite"
                  className="flex items-start gap-2.5 rounded-ui-control bg-success/[0.12] p-3 text-ui-callout text-success-text"
                >
                  <Icon
                    name="check_circle"
                    size={16}
                    className="mt-0.5 shrink-0"
                  />
                  <span className="font-medium leading-snug">
                    {successMessage}
                  </span>
                </div>
              )}

              {generalError && (
                <div
                  role="alert"
                  aria-live="polite"
                  className="flex items-start gap-2.5 rounded-ui-control bg-danger/[0.12] p-3 text-ui-callout text-danger-text"
                >
                  <Icon name="error" size={16} className="mt-0.5 shrink-0" />
                  <div className="min-w-0 flex-1 leading-snug">
                    <span className="block font-medium">
                      Đăng nhập không thành công
                    </span>
                    <span className="mt-0.5 block">{generalError}</span>
                  </div>
                </div>
              )}

              {isSuccess && (
                <div
                  role="status"
                  aria-live="polite"
                  className="flex items-center gap-2.5 rounded-ui-control bg-success/[0.12] p-3 text-ui-callout text-success-text"
                >
                  <Icon name="check_circle" size={16} className="shrink-0" />
                  <span className="font-medium">
                    Đăng nhập thành công! Đang chuyển hướng…
                  </span>
                </div>
              )}

              <form onSubmit={handleSubmit} className="space-y-4" noValidate>
                <TextField
                  label="Tên đăng nhập"
                  name="username"
                  type="text"
                  required
                  autoComplete="username"
                  spellCheck={false}
                  value={username}
                  onChange={(e) => handleUsernameChange(e.target.value)}
                  placeholder="Nhập tên đăng nhập…"
                  error={fieldErrors.username}
                  disabled={loading || isSuccess}
                  icon="person"
                />

                <TextField
                  label="Mật khẩu"
                  name="password"
                  type={showPassword ? "text" : "password"}
                  required
                  autoComplete="current-password"
                  value={password}
                  onChange={(e) => handlePasswordChange(e.target.value)}
                  placeholder="Nhập mật khẩu…"
                  error={fieldErrors.password}
                  disabled={loading || isSuccess}
                  icon="lock"
                  trailingElement={
                    <IconButton
                      type="button"
                      size="sm"
                      icon={showPassword ? "visibility_off" : "visibility"}
                      onClick={() => setShowPassword((prev) => !prev)}
                      disabled={loading || isSuccess}
                      ariaLabel={
                        showPassword ? "Ẩn mật khẩu" : "Hiển thị mật khẩu"
                      }
                    />
                  }
                />

                <div className="pt-1">
                  <Button
                    type="submit"
                    variant="filled"
                    size="lg"
                    loading={loading}
                    disabled={loading || isSuccess}
                    className="w-full"
                  >
                    {loading ? "Đang đăng nhập…" : "Đăng nhập"}
                  </Button>
                </div>
              </form>

              <div className="border-t border-hairline pt-4 text-center text-ui-callout text-ink-2">
                Chưa có tài khoản?{" "}
                <Link
                  to="/signup"
                  className="font-medium text-accent-strong hover:underline"
                >
                  Đăng ký ngay
                </Link>
              </div>
            </div>
          </UICard>

          <footer className="mt-6 text-center text-ui-subhead text-ink-3 lg:hidden">
            Hệ thống Quản lý Nhà thuốc PharmacySOA
          </footer>
        </div>
      </main>
    </div>
  );
}

export default SignInPage;
