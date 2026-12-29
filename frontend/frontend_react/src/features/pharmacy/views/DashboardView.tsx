import { useCallback, useEffect, useState } from "react";
import { useNavigate } from "react-router";
import { UICard } from "@/components/lg";
import {
  Badge,
  Button,
  EmptyState,
  Icon,
  PageHeader,
  Spinner,
} from "@/components/ui";
import { useAuth } from "@/features/auth/context/AuthContext";
import { isManagerRole } from "@/features/auth/utils/roles";
import { coreApi } from "../api/coreApi";
import { reportingApi } from "../api/reportingApi";
import { salesApi } from "../api/salesApi";
import type {
  ExpiryAlertBatch,
  ReportSummary,
  SaleOrder,
} from "../types/pharmacy";
import { formatDateTime, formatVnd, getErrorMessage } from "../utils/format";

export function DashboardView() {
  const { user } = useAuth();
  const navigate = useNavigate();
  const [summary, setSummary] = useState<ReportSummary | null>(null);
  const [recentSales, setRecentSales] = useState<SaleOrder[]>([]);
  const [expiring, setExpiring] = useState<ExpiryAlertBatch[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const [isFallback, setIsFallback] = useState(false);

  const displayName = user?.display_name || user?.username || "Dược sĩ";
  const isManager = isManagerRole(user?.role);

  const load = useCallback(async () => {
    setLoading(true);
    setError("");
    try {
      if (isManager) {
        const [rep, salesPage, exp] = await Promise.all([
          reportingApi.getSummaryWithFallback({ days: 7, completedOnly: true }),
          salesApi
            .listSales({ limit: 5 })
            .catch(() => ({ items: [], total: 0, limit: 5, offset: 0 })),
          coreApi.getExpiringAlerts(90).catch(() => []),
        ]);
        setSummary(rep.summary);
        setIsFallback(rep.isFallback);
        setRecentSales(salesPage.items);
        setExpiring(exp);
      } else {
        const [stocks, exp, lowStock, salesPage] = await Promise.all([
          coreApi.getStocks().catch(() => []),
          coreApi.getExpiringAlerts(90).catch(() => []),
          coreApi.getLowStockAlerts(50).catch(() => []),
          salesApi
            .listSales({ limit: 5 })
            .catch(() => ({ items: [], total: 0, limit: 5, offset: 0 })),
        ]);
        setSummary({
          todayRevenue: 0,
          monthRevenue: 0,
          todayOrders: salesPage.total,
          totalMedicines: stocks.length,
          expiringSoonCount: exp.length,
          lowStockCount: lowStock.length,
        });
        setIsFallback(false);
        setRecentSales(salesPage.items);
        setExpiring(exp);
      }
    } catch (err) {
      setError(getErrorMessage(err, "Không thể tải dữ liệu tổng quan."));
    } finally {
      setLoading(false);
    }
  }, [isManager]);

  useEffect(() => {
    const id = window.setTimeout(() => void load(), 0);
    return () => window.clearTimeout(id);
  }, [load]);

  const expiringCount = summary?.expiringSoonCount ?? 0;
  const lowStockCount = summary?.lowStockCount ?? 0;

  return (
    <div className="space-y-5">
      <PageHeader
        title={`Xin chào, ${displayName}`}
        description={`Theo dõi doanh thu, đơn bán và tình trạng tồn kho hôm nay.${
          isFallback
            ? " (Đang tổng hợp trực tiếp từ Core & Sales Service)"
            : ""
        }`}
        actions={
          <>
            <Button
              variant="outlined"
              size="sm"
              icon="refresh"
              onClick={load}
              loading={loading}
            >
              Làm mới
            </Button>
            <Button
              variant="filled"
              size="sm"
              icon="add"
              onClick={() => navigate("/pos")}
            >
              Tạo đơn bán
            </Button>
          </>
        }
      />

      {loading && !summary ? (
        <UICard className="flex flex-col items-center justify-center space-y-3 py-16 text-ink-2">
          <Spinner size="lg" className="text-accent-strong" />
          <p className="text-ui-body font-medium">
            Đang tải dữ liệu tổng quan…
          </p>
        </UICard>
      ) : error && !summary ? (
        <UICard>
          <EmptyState
            icon="cloud_off"
            tone="danger"
            title="Không tải được dữ liệu tổng quan"
            description={error}
            actions={
              <Button variant="filled" size="sm" onClick={load}>
                Thử lại
              </Button>
            }
          />
        </UICard>
      ) : (
        <>
          {/* Action-Required Alert Strip */}
          {(expiringCount > 0 || lowStockCount > 0) && (
            <div className="flex flex-wrap items-center gap-2 rounded-ui-card border border-hairline bg-surface px-4 py-2.5">
              <span className="inline-flex items-center gap-1.5 text-ui-subhead font-semibold text-ink">
                <Icon name="bolt" size={15} className="text-warning-text" />
                Cần xử lý:
              </span>
              {expiringCount > 0 && (
                <button
                  type="button"
                  onClick={() => navigate("/alerts")}
                  className="inline-flex cursor-pointer items-center gap-1.5 rounded-ui-control bg-danger/[0.1] px-2.5 py-1 text-ui-caption font-medium text-danger-text hover:bg-danger/[0.16]"
                >
                  <span>{expiringCount} lô sắp hết hạn</span>
                  <Icon name="chevron_right" size={13} />
                </button>
              )}
              {lowStockCount > 0 && (
                <button
                  type="button"
                  onClick={() => navigate("/alerts")}
                  className="inline-flex cursor-pointer items-center gap-1.5 rounded-ui-control bg-warning/[0.12] px-2.5 py-1 text-ui-caption font-medium text-warning-text hover:bg-warning/[0.18]"
                >
                  <span>{lowStockCount} thuốc tồn kho thấp</span>
                  <Icon name="chevron_right" size={13} />
                </button>
              )}
            </div>
          )}

          {/* Clickable KPI Stats Row */}
          <div className="grid grid-cols-2 gap-3 xl:grid-cols-4">
            {isManager ? (
              <button
                type="button"
                onClick={() => navigate("/reports")}
                className="lg-ui-card lg-ui-card--pad flex cursor-pointer flex-col gap-1 text-left transition-colors hover:border-hairline-strong"
              >
                <div className="flex items-center justify-between text-ui-callout text-ink-2">
                  <span>Doanh thu hôm nay</span>
                  <Icon name="payments" size={16} className="text-ink-3" />
                </div>
                <div className="flex items-baseline gap-2">
                  <span className="truncate text-ui-metric tabular-nums text-ink">
                    {formatVnd(summary?.todayRevenue ?? 0)}
                  </span>
                </div>
                <p className="text-ui-caption text-ink-3">Xem báo cáo →</p>
              </button>
            ) : (
              <button
                type="button"
                onClick={() => navigate("/medicines")}
                className="lg-ui-card lg-ui-card--pad flex cursor-pointer flex-col gap-1 text-left transition-colors hover:border-hairline-strong"
              >
                <div className="flex items-center justify-between text-ui-callout text-ink-2">
                  <span>Danh mục thuốc</span>
                  <Icon name="medication" size={16} className="text-ink-3" />
                </div>
                <div className="flex items-baseline gap-2">
                  <span className="truncate text-ui-metric tabular-nums text-ink">
                    {summary?.totalMedicines ?? 0}
                  </span>
                  <span className="text-ui-subhead text-ink-2">loại</span>
                </div>
                <p className="text-ui-caption text-ink-3">Xem danh mục →</p>
              </button>
            )}

            <button
              type="button"
              onClick={() => navigate("/pos")}
              className="lg-ui-card lg-ui-card--pad flex cursor-pointer flex-col gap-1 text-left transition-colors hover:border-hairline-strong"
            >
              <div className="flex items-center justify-between text-ui-callout text-ink-2">
                <span>{isManager ? "Đơn bán hôm nay" : "Tổng đơn bán"}</span>
                <Icon
                  name="add_shopping_cart"
                  size={16}
                  className="text-ink-3"
                />
              </div>
              <div className="flex items-baseline gap-2">
                <span className="text-ui-metric tabular-nums text-ink">
                  {summary?.todayOrders ?? 0}
                </span>
                <span className="text-ui-subhead text-ink-2">đơn</span>
              </div>
              <p className="truncate text-ui-caption tabular-nums text-ink-3">
                {isManager
                  ? `Tháng: ${formatVnd(summary?.monthRevenue ?? 0)} →`
                  : "Mở màn POS →"}
              </p>
            </button>

            <button
              type="button"
              onClick={() => navigate("/alerts")}
              className="lg-ui-card lg-ui-card--pad flex cursor-pointer flex-col gap-1 text-left transition-colors hover:border-hairline-strong"
            >
              <div className="flex items-center justify-between text-ui-callout text-ink-2">
                <span>Lô sắp hết hạn</span>
                <Icon name="warning" size={16} className="text-ink-3" />
              </div>
              <div className="flex items-baseline gap-2">
                <span className="text-ui-metric tabular-nums text-ink">
                  {expiringCount}
                </span>
                <span className="text-ui-subhead text-ink-2">lô</span>
              </div>
              <p className="text-ui-caption text-ink-3">
                {expiringCount > 0 ? "Cần kiểm tra FEFO →" : "Ổn định →"}
              </p>
            </button>

            <button
              type="button"
              onClick={() => navigate("/alerts")}
              className="lg-ui-card lg-ui-card--pad flex cursor-pointer flex-col gap-1 text-left transition-colors hover:border-hairline-strong"
            >
              <div className="flex items-center justify-between text-ui-callout text-ink-2">
                <span>Thuốc tồn kho thấp</span>
                <Icon name="inventory_2" size={16} className="text-ink-3" />
              </div>
              <div className="flex items-baseline gap-2">
                <span className="text-ui-metric tabular-nums text-ink">
                  {lowStockCount}
                </span>
                <span className="text-ui-subhead text-ink-2">mặt hàng</span>
              </div>
              <p className="text-ui-caption text-ink-3">
                {lowStockCount > 0 ? "Dưới 50 đơn vị →" : "Đủ hàng →"}
              </p>
            </button>
          </div>

          {/* Quick Actions Bar */}
          <UICard className="flex flex-wrap items-center justify-between gap-3 p-4">
            <div className="text-ui-subhead font-medium text-ink-2">
              Lối tắt vận hành
            </div>
            <div className="flex flex-wrap items-center gap-2">
              <Button
                variant="outlined"
                size="sm"
                icon="add_shopping_cart"
                onClick={() => navigate("/pos")}
              >
                Bán hàng (POS)
              </Button>
              <Button
                variant="outlined"
                size="sm"
                icon="inventory_2"
                onClick={() => navigate("/imports")}
              >
                Lập phiếu nhập
              </Button>
              <Button
                variant="outlined"
                size="sm"
                icon="science"
                onClick={() => navigate("/medicines")}
              >
                Kho & Danh mục thuốc
              </Button>
              <Button
                variant="outlined"
                size="sm"
                icon="domain"
                onClick={() => navigate("/suppliers")}
              >
                Nhà cung cấp
              </Button>
              {isManager && (
                <Button
                  variant="outlined"
                  size="sm"
                  icon="analytics"
                  onClick={() => navigate("/reports")}
                >
                  Xem báo cáo
                </Button>
              )}
            </div>
          </UICard>

          {/* Two-Column Workspace Layout */}
          <div className="grid grid-cols-1 gap-5 xl:grid-cols-[minmax(0,1fr)_340px]">
            {/* Main Column: Recent Sales */}
            <UICard padded={false}>
              <div className="flex items-center justify-between border-b border-hairline px-card-ui py-3.5">
                <div className="min-w-0">
                  <h2 className="text-ui-title-3 text-ink">Đơn bán gần đây</h2>
                  <p className="text-ui-callout text-ink-2">
                    Các hóa đơn mới nhất trong hệ thống
                  </p>
                </div>
                <button
                  type="button"
                  onClick={() => navigate("/pos")}
                  className="shrink-0 cursor-pointer text-ui-caption font-medium text-accent-strong hover:underline"
                >
                  Xem tất cả
                </button>
              </div>

              {recentSales.length === 0 ? (
                <div className="px-card-ui py-10 text-center text-ui-callout text-ink-3">
                  Chưa có đơn bán nào.
                </div>
              ) : (
                <>
                  {/* Desktop Table */}
                  <div className="hidden md:block lg-table__scroll">
                    <table className="lg-table">
                      <caption className="sr-only">
                        Danh sách đơn bán hàng gần đây
                      </caption>
                      <thead>
                        <tr>
                          <th scope="col">Mã Đơn</th>
                          <th scope="col">Thời Gian</th>
                          <th scope="col">Trạng Thái</th>
                          <th scope="col">Thanh Toán</th>
                          <th scope="col" data-align="end">
                            Tổng Tiền
                          </th>
                        </tr>
                      </thead>
                      <tbody>
                        {recentSales.map((s) => (
                          <tr key={s.id}>
                            <td className="font-semibold tabular-nums">
                              #{s.id}
                            </td>
                            <td className="tabular-nums text-ink-2">
                              {formatDateTime(s.createdAt)}
                            </td>
                            <td>
                              <Badge
                                tone={
                                  s.status === "COMPLETED"
                                    ? "success"
                                    : s.status === "CANCELLED"
                                    ? "danger"
                                    : "warning"
                                }
                              >
                                {s.status === "COMPLETED"
                                  ? "Hoàn tất"
                                  : s.status === "CANCELLED"
                                  ? "Đã hủy"
                                  : "Chờ xử lý"}
                              </Badge>
                            </td>
                            <td>
                              <Badge
                                tone={
                                  s.paymentStatus === "PAID"
                                    ? "success"
                                    : "neutral"
                                }
                              >
                                {s.paymentStatus === "PAID"
                                  ? "Đã trả"
                                  : s.paymentStatus === "REFUNDED"
                                  ? "Hoàn tiền"
                                  : "Chưa trả"}
                              </Badge>
                            </td>
                            <td
                              data-align="end"
                              className="font-medium tabular-nums"
                            >
                              {formatVnd(s.totalPrice)}
                            </td>
                          </tr>
                        ))}
                      </tbody>
                    </table>
                  </div>

                  {/* Mobile List */}
                  <div className="divide-y divide-hairline md:hidden">
                    {recentSales.map((s) => (
                      <div key={s.id} className="space-y-1.5 p-card-ui">
                        <div className="flex items-center justify-between gap-2">
                          <span className="text-ui-headline tabular-nums text-ink">
                            Đơn #{s.id}
                          </span>
                          <span className="text-ui-headline tabular-nums text-ink">
                            {formatVnd(s.totalPrice)}
                          </span>
                        </div>
                        <div className="flex flex-wrap items-center gap-1.5">
                          <Badge
                            tone={
                              s.status === "COMPLETED"
                                ? "success"
                                : s.status === "CANCELLED"
                                ? "danger"
                                : "warning"
                            }
                          >
                            {s.status === "COMPLETED"
                              ? "Hoàn tất"
                              : s.status === "CANCELLED"
                              ? "Đã hủy"
                              : "Chờ xử lý"}
                          </Badge>
                          <Badge
                            tone={
                              s.paymentStatus === "PAID" ? "success" : "neutral"
                            }
                          >
                            {s.paymentStatus === "PAID"
                              ? "Đã trả"
                              : s.paymentStatus === "REFUNDED"
                              ? "Hoàn tiền"
                              : "Chưa trả"}
                          </Badge>
                        </div>
                        <p className="text-ui-caption tabular-nums text-ink-3">
                          {formatDateTime(s.createdAt)}
                        </p>
                      </div>
                    ))}
                  </div>
                </>
              )}
            </UICard>

            {/* Right Rail: Expiring Alerts */}
            <aside className="space-y-4">
              <UICard padded={false}>
                <div className="flex items-center justify-between border-b border-hairline px-4 py-3">
                  <div className="flex items-center gap-2">
                    <Icon name="warning" size={15} className="text-ink-2" />
                    <h2 className="text-ui-headline text-ink">
                      Cảnh báo hạn dùng
                    </h2>
                  </div>
                  <button
                    type="button"
                    onClick={() => navigate("/alerts")}
                    className="cursor-pointer text-ui-caption font-medium text-accent-strong hover:underline"
                  >
                    Xem tất cả ({expiring.length})
                  </button>
                </div>

                {expiring.length > 0 ? (
                  <div className="divide-y divide-hairline">
                    {expiring.slice(0, 5).map((b) => (
                      <button
                        key={b.batchId}
                        type="button"
                        onClick={() => navigate("/alerts")}
                        className="flex w-full cursor-pointer items-start justify-between gap-2 px-4 py-2.5 text-left transition-colors hover:bg-ink/[0.03]"
                      >
                        <div className="min-w-0 flex-1">
                          <div className="truncate text-ui-callout font-medium text-ink">
                            {b.medicineName}
                          </div>
                          <div className="truncate text-ui-caption text-ink-2">
                            Lô {b.batchNumber} · Tồn {b.quantity} {b.baseUnit}
                          </div>
                        </div>
                        <Badge
                          tone={b.daysUntilExpiry <= 30 ? "danger" : "warning"}
                          mono
                          className="shrink-0"
                        >
                          {b.daysUntilExpiry <= 0
                            ? "Hết hạn"
                            : `${b.daysUntilExpiry} ngày`}
                        </Badge>
                      </button>
                    ))}
                  </div>
                ) : (
                  <div className="px-4 py-6 text-center text-ui-callout text-ink-3">
                    Không có lô thuốc sắp hết hạn trong 90 ngày tới.
                  </div>
                )}
              </UICard>
            </aside>
          </div>
        </>
      )}
    </div>
  );
}
