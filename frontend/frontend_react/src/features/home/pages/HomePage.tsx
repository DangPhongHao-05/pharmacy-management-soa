import { useCallback, useEffect, useMemo, useState } from "react";
import { useLocation, useNavigate } from "react-router";
import { Switch, UICard, UICardHeader, useToast } from "@/components/lg";
import { Badge, Button, EmptyState, Modal, PageHeader, TextField } from "@/components/ui";
import { useTheme } from "@/hooks/useTheme";
import { useAuth } from "@/features/auth/context/AuthContext";
import { isManagerRole } from "@/features/auth/utils/roles";
import { AuthApi } from "@/features/auth/api/AuthApi";
import { ProfileView } from "@/features/auth/components/ProfileView";
import { coreApi } from "@/features/pharmacy/api/coreApi";
import { reportingApi } from "@/features/pharmacy/api/reportingApi";
import type {
  AuthInstanceInfo,
  ExpiryAlertBatch,
  LowStockAlert,
} from "@/features/pharmacy/types/pharmacy";
import { DashboardView } from "@/features/pharmacy/views/DashboardView";
import { SalesPosView } from "@/features/pharmacy/views/SalesPosView";
import { CustomersView } from "@/features/pharmacy/views/CustomersView";
import { MedicinesView } from "@/features/pharmacy/views/MedicinesView";
import { ImportsView } from "@/features/pharmacy/views/ImportsView";
import { AlertsView } from "@/features/pharmacy/views/AlertsView";
import { SuppliersView } from "@/features/pharmacy/views/SuppliersView";
import { EmployeesView } from "@/features/pharmacy/views/EmployeesView";
import { ReportsView } from "@/features/pharmacy/views/ReportsView";
import { Header, type BreadcrumbSegment } from "../components/Header";
import { Sidebar, type SidebarRoute } from "../components/Sidebar";
import { CommandPalette } from "../components/CommandPalette";

const ROUTE_TITLES: Record<string, string> = {
  "/": "Tổng quan",
  "/pos": "Bán hàng (POS)",
  "/customers": "Khách hàng & Tích điểm",
  "/medicines": "Kho & Thuốc",
  "/imports": "Nhập kho",
  "/alerts": "Cảnh báo kho",
  "/suppliers": "Nhà cung cấp",
  "/employees": "Nhân viên",
  "/reports": "Thống kê & Báo cáo",
  "/profile": "Hồ sơ cá nhân",
  "/settings": "Cài đặt hệ thống",
};

const PHARMACY_STORAGE_KEY = "pharmacy_soa_local_profile";

interface PharmacyLocalSettings {
  name: string;
  license: string;
  phone: string;
  address: string;
}

const DEFAULT_PHARMACY: PharmacyLocalSettings = {
  name: "Nhà Thuốc PharmacySOA",
  license: "GPP-4829/2026-QNU",
  phone: "0256 3846 123",
  address: "170 An Dương Vương, TP. Quy Nhơn, Bình Định",
};

function loadPharmacySettings(): PharmacyLocalSettings {
  try {
    const raw = localStorage.getItem(PHARMACY_STORAGE_KEY);
    if (raw) {
      return {
        ...DEFAULT_PHARMACY,
        ...(JSON.parse(raw) as Partial<PharmacyLocalSettings>),
      };
    }
  } catch {
    // ignore
  }
  return DEFAULT_PHARMACY;
}

function HomePage() {
  const { user, signout } = useAuth();
  const isManager = isManagerRole(user?.role);
  const { isDark, setTheme, toggleTheme } = useTheme();
  const pushToast = useToast();
  const location = useLocation();
  const navigate = useNavigate();

  const currentPath =
    location.pathname in ROUTE_TITLES ? location.pathname : "/";

  const [isSidebarOpen, setIsSidebarOpen] = useState(() =>
    typeof window !== "undefined" ? window.innerWidth >= 1024 : true
  );
  const [isCommandOpen, setIsCommandOpen] = useState(false);

  const [expiringAlerts, setExpiringAlerts] = useState<ExpiryAlertBatch[]>([]);
  const [lowStockAlerts, setLowStockAlerts] = useState<LowStockAlert[]>([]);
  const [alertCountOverride, setAlertCountOverride] = useState<number | null>(
    null
  );

  const [pharmacy, setPharmacy] =
    useState<PharmacyLocalSettings>(loadPharmacySettings);
  const [editPharmacyOpen, setEditPharmacyOpen] = useState(false);
  const [authInstance, setAuthInstance] = useState<AuthInstanceInfo | null>(
    null
  );
  const [reportHealthy, setReportHealthy] = useState<boolean | null>(null);
  const [checkingHealth, setCheckingHealth] = useState(false);

  const alertCount =
    alertCountOverride ?? expiringAlerts.length + lowStockAlerts.length;

  const loadAlerts = useCallback(async () => {
    try {
      const [exp, low] = await Promise.all([
        coreApi.getExpiringAlerts(90).catch(() => []),
        coreApi.getLowStockAlerts(50).catch(() => []),
      ]);
      setExpiringAlerts(exp);
      setLowStockAlerts(low);
      setAlertCountOverride(exp.length + low.length);
    } catch {
      // ignore
    }
  }, []);

  const checkHealth = useCallback(async () => {
    setCheckingHealth(true);
    try {
      const [inst, rep] = await Promise.all([
        AuthApi.getInstance().catch(() => null),
        reportingApi.getHealth().catch(() => null),
      ]);
      setAuthInstance(inst);
      setReportHealthy(rep?.status === "ok");
    } finally {
      setCheckingHealth(false);
    }
  }, []);

  useEffect(() => {
    const id = window.setTimeout(() => void loadAlerts(), 0);
    return () => window.clearTimeout(id);
  }, [loadAlerts]);

  useEffect(() => {
    if (currentPath !== "/settings") return;
    const id = window.setTimeout(() => void checkHealth(), 0);
    return () => window.clearTimeout(id);
  }, [currentPath, checkHealth]);

  // Global Ctrl+K / Cmd+K shortcut for Command Palette
  useEffect(() => {
    const handleKeyDown = (e: KeyboardEvent) => {
      if ((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === "k") {
        e.preventDefault();
        setIsCommandOpen((prev) => !prev);
      }
    };
    window.addEventListener("keydown", handleKeyDown);
    return () => window.removeEventListener("keydown", handleKeyDown);
  }, []);

  const handleShowToast = useCallback(
    (message: string, type: "success" | "error" | "info" = "success") => {
      pushToast({ title: message, tone: type === "error" ? "danger" : type });
    },
    [pushToast]
  );

  const handleSignOut = async () => {
    await signout();
    navigate("/signin", { replace: true });
  };

  const breadcrumbs: BreadcrumbSegment[] = useMemo(() => {
    const root: BreadcrumbSegment = {
      label: "PharmacySOA",
      onClick: () => navigate("/"),
    };
    return [root, { label: ROUTE_TITLES[currentPath] || "Tổng quan" }];
  }, [currentPath, navigate]);

  const handleNavigate = useCallback(
    (path: string | SidebarRoute) => {
      navigate(path);
    },
    [navigate]
  );

  return (
    <div
      className="lg-root lg-app min-h-dvh bg-canvas-subtle text-ink flex items-start"
      data-density="product"
    >
      <Sidebar
        currentPath={currentPath}
        isOpen={isSidebarOpen}
        onCloseMobile={() => setIsSidebarOpen(false)}
        onOpenMobileMenu={() => setIsSidebarOpen(true)}
        onNavigate={handleNavigate}
        alertCount={alertCount}
        isManager={isManager}
      />

      {/* Main Content Column */}
      <div className="flex min-h-dvh min-w-0 flex-1 flex-col">
        <Header
          user={user}
          onLogout={handleSignOut}
          onToggleSidebar={() => setIsSidebarOpen((prev) => !prev)}
          isSidebarOpen={isSidebarOpen}
          breadcrumbs={breadcrumbs}
          onOpenCommandPalette={() => setIsCommandOpen(true)}
          onNavigate={handleNavigate}
          expiringAlerts={expiringAlerts}
          lowStockAlerts={lowStockAlerts}
          onRefreshAlerts={() => void loadAlerts()}
        />

        <main id="main" className="w-full flex-1 px-app pt-5 pb-24 md:pb-10">
          <div className="mx-auto w-full max-w-wide">
            {currentPath === "/" && <DashboardView />}
            {currentPath === "/pos" && <SalesPosView />}
            {currentPath === "/customers" && <CustomersView />}
            {currentPath === "/medicines" && <MedicinesView />}
            {currentPath === "/imports" && <ImportsView />}
            {currentPath === "/alerts" && (
              <AlertsView onCountChange={setAlertCountOverride} />
            )}
            {currentPath === "/suppliers" && <SuppliersView />}
            {currentPath === "/employees" &&
              (isManager ? (
                <EmployeesView />
              ) : (
                <UICard>
                  <EmptyState
                    icon="admin_panel_settings"
                    title="Không có quyền truy cập"
                    description="Chức năng quản lý nhân viên chỉ dành cho Quản lý (MANAGER)."
                    actions={
                      <Button variant="filled" size="sm" onClick={() => navigate("/")}>
                        Về tổng quan
                      </Button>
                    }
                  />
                </UICard>
              ))}
            {currentPath === "/reports" &&
              (isManager ? (
                <ReportsView />
              ) : (
                <UICard>
                  <EmptyState
                    icon="admin_panel_settings"
                    title="Không có quyền truy cập"
                    description="Báo cáo doanh thu và thống kê chỉ dành cho Quản lý (MANAGER)."
                    actions={
                      <Button variant="filled" size="sm" onClick={() => navigate("/")}>
                        Về tổng quan
                      </Button>
                    }
                  />
                </UICard>
              ))}

            {currentPath === "/profile" && (
              <ProfileView
                onBack={() => navigate("/")}
                onShowToast={handleShowToast}
              />
            )}

            {currentPath === "/settings" && (
              <div className="mx-auto max-w-3xl space-y-6">
                <PageHeader
                  title="Cài đặt hệ thống"
                  description="Tùy chỉnh giao diện, thông tin nhà thuốc và trạng thái dịch vụ SOA"
                  actions={
                    <Button
                      variant="outlined"
                      size="sm"
                      icon="arrow_back"
                      onClick={() => navigate("/")}
                    >
                      Tổng quan
                    </Button>
                  }
                />

                <UICard padded={false} className="divide-y divide-hairline">
                  <div className="p-card-ui">
                    <Switch
                      checked={isDark}
                      onChange={(checked) =>
                        setTheme(checked ? "dark" : "light")
                      }
                      label="Giao diện tối (Dark Mode)"
                      description="Chuyển đổi bảng màu nền tối tương phản cao cho môi trường ánh sáng yếu."
                    />
                  </div>
                </UICard>

                <UICard>
                  <UICardHeader
                    title="Thông tin nhà thuốc"
                    caption="Lưu trữ cục bộ trên trình duyệt này"
                    action={
                      <Button
                        variant="outlined"
                        size="sm"
                        onClick={() => setEditPharmacyOpen(true)}
                      >
                        Chỉnh sửa
                      </Button>
                    }
                  />
                  <dl className="divide-y divide-hairline text-ui-body">
                    <div className="flex gap-4 py-2.5">
                      <dt className="w-36 shrink-0 text-ui-callout text-ink-2">
                        Tên nhà thuốc
                      </dt>
                      <dd className="text-ink">{pharmacy.name}</dd>
                    </div>
                    <div className="flex gap-4 py-2.5">
                      <dt className="w-36 shrink-0 text-ui-callout text-ink-2">
                        Số giấy phép GPP
                      </dt>
                      <dd className="font-mono text-ink">{pharmacy.license}</dd>
                    </div>
                    <div className="flex gap-4 py-2.5">
                      <dt className="w-36 shrink-0 text-ui-callout text-ink-2">
                        Số điện thoại
                      </dt>
                      <dd className="tabular-nums text-ink">
                        {pharmacy.phone}
                      </dd>
                    </div>
                    <div className="flex gap-4 py-2.5">
                      <dt className="w-36 shrink-0 text-ui-callout text-ink-2">
                        Địa chỉ
                      </dt>
                      <dd className="text-ink">{pharmacy.address}</dd>
                    </div>
                  </dl>
                </UICard>

                <UICard>
                  <UICardHeader
                    title="Trạng thái dịch vụ SOA"
                    caption="Kiểm tra kết nối Auth & Reporting Service"
                    action={
                      <Button
                        variant="outlined"
                        size="sm"
                        loading={checkingHealth}
                        onClick={checkHealth}
                      >
                        Kiểm tra
                      </Button>
                    }
                  />
                  <ul className="divide-y divide-hairline text-ui-callout">
                    <li className="flex items-center justify-between gap-3 py-2.5">
                      <span className="text-ink-2">
                        Auth Service (/api/auth/instance)
                      </span>
                      <Badge tone={authInstance ? "success" : "neutral"}>
                        {authInstance
                          ? `Online · ${
                              authInstance.hostname || authInstance.port || ""
                            }`
                          : "Không phản hồi"}
                      </Badge>
                    </li>
                    <li className="flex items-center justify-between gap-3 py-2.5">
                      <span className="text-ink-2">
                        Reporting Service (/api/report/health)
                      </span>
                      <Badge
                        tone={
                          reportHealthy === true
                            ? "success"
                            : reportHealthy === false
                            ? "warning"
                            : "neutral"
                        }
                      >
                        {reportHealthy === true
                          ? "Online"
                          : reportHealthy === false
                          ? "Tổng hợp dự phòng"
                          : "Chưa kiểm tra"}
                      </Badge>
                    </li>
                  </ul>
                </UICard>
              </div>
            )}
          </div>
        </main>
      </div>

      {/* Global Command Palette */}
      <CommandPalette
        isOpen={isCommandOpen}
        onClose={() => setIsCommandOpen(false)}
        onNavigate={handleNavigate}
        isDark={isDark}
        onToggleTheme={toggleTheme}
        alertCount={alertCount}
        isManager={isManager}
      />

      {/* Edit Pharmacy Modal */}
      <Modal
        isOpen={editPharmacyOpen}
        onClose={() => setEditPharmacyOpen(false)}
        title="Cập nhật thông tin nhà thuốc"
        subtitle="Lưu trữ cục bộ trên trình duyệt này."
        icon="domain"
        maxWidthClass="max-w-md"
        footer={
          <>
            <Button
              variant="outlined"
              onClick={() => setEditPharmacyOpen(false)}
            >
              Hủy
            </Button>
            <Button
              variant="filled"
              onClick={() => {
                localStorage.setItem(
                  PHARMACY_STORAGE_KEY,
                  JSON.stringify(pharmacy)
                );
                setEditPharmacyOpen(false);
                handleShowToast("Đã lưu thông tin nhà thuốc");
              }}
            >
              Lưu thay đổi
            </Button>
          </>
        }
      >
        <div className="space-y-3">
          <TextField
            label="Tên nhà thuốc"
            value={pharmacy.name}
            onChange={(e) =>
              setPharmacy((p) => ({ ...p, name: e.target.value }))
            }
          />
          <TextField
            label="Số giấy phép GPP"
            value={pharmacy.license}
            onChange={(e) =>
              setPharmacy((p) => ({ ...p, license: e.target.value }))
            }
          />
          <TextField
            label="Số điện thoại"
            value={pharmacy.phone}
            onChange={(e) =>
              setPharmacy((p) => ({ ...p, phone: e.target.value }))
            }
          />
          <TextField
            label="Địa chỉ"
            multiline
            rows={2}
            value={pharmacy.address}
            onChange={(e) =>
              setPharmacy((p) => ({ ...p, address: e.target.value }))
            }
          />
        </div>
      </Modal>
    </div>
  );
}

export default HomePage;
