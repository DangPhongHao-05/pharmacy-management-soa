import { useCallback, useEffect, useMemo, useState } from "react";
import {
  BarChart,
  BarList,
  Metric,
  SegmentedControl,
  Switch,
  UICard,
  UICardHeader,
  useToast,
} from "@/components/lg";
import {
  Badge,
  Button,
  EmptyState,
  PageHeader,
  Select,
  Spinner,
} from "@/components/ui";
import { AuthApi } from "@/features/auth/api/AuthApi";
import { reportingApi } from "../api/reportingApi";
import type {
  InventoryAnalytics,
  LoyaltyAnalytics,
  ProcurementAnalytics,
  ProfitAnalytics,
  RevenuePoint,
  SalesAnalytics,
} from "../types/pharmacy";
import { downloadCsv } from "../utils/csvExport";
import {
  formatDate,
  formatVnd,
  getErrorMessage,
  toDateInputValue,
} from "../utils/format";

type ReportTab = "sales" | "profit" | "payments" | "inventory" | "procurement" | "staff";
type PeriodPreset = "today" | "7" | "30" | "90" | "month" | "custom";

function formatShortVnd(value: number): string {
  if (Math.abs(value) >= 1_000_000) {
    return `${(value / 1_000_000).toFixed(1)}tr`;
  }
  if (Math.abs(value) >= 1_000) {
    return `${Math.round(value / 1_000)}k`;
  }
  return String(Math.round(value));
}

function getTierBadge(tier?: string, daysLeft = 0): {
  label: string;
  tone: "danger" | "warning" | "info" | "success";
} {
  if (tier === "EXPIRED" || daysLeft <= 0) {
    return { label: "Đã hết hạn", tone: "danger" };
  }
  if (tier === "D1_30" || daysLeft <= 30) {
    return { label: "1–30 ngày", tone: "danger" };
  }
  if (tier === "D31_60" || daysLeft <= 60) {
    return { label: "31–60 ngày", tone: "warning" };
  }
  return { label: "61–90 ngày", tone: "info" };
}

export function ReportsView() {
  const pushToast = useToast();
  const [tab, setTab] = useState<ReportTab>("sales");

  // Date range controls
  const [preset, setPreset] = useState<PeriodPreset>("30");
  const [customFrom, setCustomFrom] = useState(() => {
    const d = new Date();
    d.setDate(d.getDate() - 29);
    return toDateInputValue(d);
  });
  const [customTo, setCustomTo] = useState(() => toDateInputValue(new Date()));
  const [completedOnly, setCompletedOnly] = useState(true);

  // Inventory filter controls
  const [expDays, setExpDays] = useState(90);
  const [lowThreshold, setLowThreshold] = useState(50);

  // Data states
  const [salesData, setSalesData] = useState<SalesAnalytics | null>(null);
  const [profitData, setProfitData] = useState<ProfitAnalytics | null>(null);
  const [revenueSeries, setRevenueSeries] = useState<RevenuePoint[]>([]);
  const [invData, setInvData] = useState<InventoryAnalytics | null>(null);
  const [procData, setProcData] = useState<ProcurementAnalytics | null>(null);
  const [loyaltyData, setLoyaltyData] = useState<LoyaltyAnalytics | null>(null);
  const [staffMap, setStaffMap] = useState<Map<number, string>>(new Map());

  const [loading, setLoading] = useState(true);

  useEffect(() => {
    let active = true;
    AuthApi.getUsers()
      .then((res) => {
        if (!active) return;
        const map = new Map<number, string>();
        for (const u of res.data ?? []) {
          if (u.id) {
            const label = u.display_name?.trim() || u.username?.trim();
            if (label) map.set(u.id, label);
          }
        }
        setStaffMap(map);
      })
      .catch(() => {
        // Fallback sang username từ báo cáo hoặc NV #id
      });
    return () => {
      active = false;
    };
  }, []);

  const getStaffLabel = useCallback(
    (userId: number, username?: string | null): string => {
      const fromMap = staffMap.get(userId);
      if (fromMap) return fromMap;
      if (username && username.trim()) return username.trim();
      return `NV #${userId}`;
    },
    [staffMap]
  );

  const resolvedQuery = useMemo(() => {
    const today = new Date();
    if (preset === "today") {
      const iso = toDateInputValue(today);
      return { fromDate: iso, toDate: iso, days: 1 };
    }
    if (preset === "month") {
      const monthStart = new Date(today.getFullYear(), today.getMonth(), 1);
      const fromDate = toDateInputValue(monthStart);
      const toDate = toDateInputValue(today);
      const diff = Math.max(1, today.getDate());
      return { fromDate, toDate, days: diff };
    }
    if (preset === "custom") {
      return { fromDate: customFrom, toDate: customTo, days: 30 };
    }
    const num = Number(preset);
    return { fromDate: undefined, toDate: undefined, days: num };
  }, [preset, customFrom, customTo]);

  const loadSalesAndRevenue = useCallback(async () => {
    const [analytics, rev] = await Promise.all([
      reportingApi.getSalesAnalytics({
        days: resolvedQuery.days,
        fromDate: resolvedQuery.fromDate,
        toDate: resolvedQuery.toDate,
        completedOnly,
      }),
      reportingApi.getRevenue({
        days: Math.min(Math.max(resolvedQuery.days, 1), 90),
        fromDate: resolvedQuery.fromDate,
        toDate: resolvedQuery.toDate,
        completedOnly,
      }),
    ]);
    setSalesData(analytics);
    setRevenueSeries(rev);
  }, [resolvedQuery, completedOnly]);

  const loadActiveTab = useCallback(async () => {
    setLoading(true);
    try {
      if (tab === "sales" || tab === "payments") {
        await loadSalesAndRevenue();
      } else if (tab === "profit") {
        setProfitData(
          await reportingApi.getProfitAnalytics({
            days: resolvedQuery.days,
            fromDate: resolvedQuery.fromDate,
            toDate: resolvedQuery.toDate,
            completedOnly,
            expiringDays: expDays,
          })
        );
      } else if (tab === "inventory") {
        setInvData(
          await reportingApi.getInventoryAnalytics({
            expiringDays: expDays,
            lowStockThreshold: lowThreshold,
            salesWindowDays: 30,
          })
        );
      } else if (tab === "procurement") {
        setProcData(
          await reportingApi.getProcurementAnalytics({
            days: resolvedQuery.days,
            fromDate: resolvedQuery.fromDate,
            toDate: resolvedQuery.toDate,
          })
        );
      } else if (tab === "staff") {
        const [analytics, loyalty] = await Promise.all([
          reportingApi.getSalesAnalytics({
            days: resolvedQuery.days,
            fromDate: resolvedQuery.fromDate,
            toDate: resolvedQuery.toDate,
            completedOnly,
          }),
          reportingApi.getLoyaltyAnalytics(),
        ]);
        setSalesData(analytics);
        setLoyaltyData(loyalty);
      }
    } catch (err) {
      pushToast({
        title: getErrorMessage(err, "Không tải được dữ liệu báo cáo"),
        tone: "danger",
      });
    } finally {
      setLoading(false);
    }
  }, [tab, loadSalesAndRevenue, expDays, lowThreshold, resolvedQuery, completedOnly, pushToast]);

  useEffect(() => {
    const id = window.setTimeout(() => void loadActiveTab(), 0);
    return () => window.clearTimeout(id);
  }, [loadActiveTab]);

  const handleExportCsv = () => {
    const stamp = toDateInputValue(new Date());
    if (tab === "sales" && salesData) {
      downloadCsv(
        `bao-cao-ban-hang-${stamp}.csv`,
        ["Tên thuốc", "Số lượng (đơn vị gốc)", "Doanh thu"],
        salesData.topMedicines.map((m) => [
          m.medicineName,
          m.soldQuantity,
          m.revenue,
        ])
      );
      return;
    }
    if (tab === "profit" && profitData) {
      downloadCsv(
        `bao-cao-loi-nhuan-${stamp}.csv`,
        ["Thuốc", "SL cơ sở", "Doanh thu thuần", "Giá vốn (COGS)", "Lợi nhuận gộp", "Biên LN (%)"],
        profitData.topProfitMedicines.map((m) => [
          m.medicineName,
          m.soldQuantityBase,
          m.revenue,
          m.cogs,
          m.grossProfit,
          m.grossMarginPct,
        ])
      );
      return;
    }
    if (tab === "payments" && salesData) {
      downloadCsv(
        `bao-cao-thanh-toan-${stamp}.csv`,
        ["Phương thức", "Số giao dịch", "Số tiền", "Tỷ trọng (%)"],
        salesData.paymentBreakdown.map((p) => [
          p.label,
          p.transactions,
          p.amount,
          p.sharePct,
        ])
      );
      return;
    }
    if (tab === "inventory" && invData) {
      downloadCsv(
        `bao-cao-ton-kho-hsd-${stamp}.csv`,
        ["Tên thuốc", "Số lô", "Tồn kho", "Hạn sử dụng", "Số ngày còn lại", "Mức cảnh báo"],
        invData.expiringBatches.map((b) => [
          b.medicineName,
          b.batchNumber,
          b.quantity,
          formatDate(b.expiryDate),
          b.daysUntilExpiry,
          b.tier ?? b.alertLevel,
        ])
      );
      return;
    }
    if (tab === "procurement" && procData) {
      downloadCsv(
        `bao-cao-nhap-hang-${stamp}.csv`,
        ["Nhà cung cấp", "Số phiếu nhập", "Tổng tiền nhập", "Tỷ trọng (%)"],
        procData.supplierBreakdown.map((s) => [
          s.supplierName,
          s.receiptCount,
          s.totalAmount,
          s.sharePct,
        ])
      );
      return;
    }
    if (tab === "staff" && salesData) {
      downloadCsv(
        `bao-cao-nhan-vien-${stamp}.csv`,
        ["Nhân viên", "Số đơn", "Đơn hủy", "Giảm giá", "Doanh thu thuần", "AOV", "Cảnh báo"],
        salesData.staffPerformance.map((s) => [
          getStaffLabel(s.userId, s.username),
          s.orders,
          s.cancelledOrders,
          s.totalDiscount,
          s.netRevenue,
          s.averageOrderValue,
          s.anomalyReasons.join("; "),
        ])
      );
    }
  };

  const totalPaidAmount = useMemo(
    () =>
      (salesData?.paymentBreakdown ?? []).reduce((sum, p) => sum + p.amount, 0),
    [salesData]
  );

  return (
    <div className="space-y-5">
      <PageHeader
        title="Thống kê & Báo cáo"
        description="Phân tích doanh thu, khung giờ cao điểm, thanh toán, tồn kho/HSD, nhập hàng, nhân viên và hội viên Zalo"
        actions={
          <>
            <Button
              variant="outlined"
              size="sm"
              icon="download"
              onClick={handleExportCsv}
              disabled={loading}
            >
              Xuất CSV
            </Button>
            <Button
              variant="outlined"
              size="sm"
              icon="refresh"
              loading={loading}
              onClick={() => void loadActiveTab()}
            >
              Làm mới
            </Button>
          </>
        }
      />

      {/* Tabs */}
      <div className="overflow-x-auto">
        <SegmentedControl
          aria-label="Chọn nhóm báo cáo"
          size="sm"
          value={tab}
          onChange={(v) => setTab(v as ReportTab)}
          options={[
            { value: "sales", label: "Bán hàng" },
            { value: "profit", label: "Lợi nhuận & Tài chính" },
            { value: "payments", label: "Thanh toán" },
            { value: "inventory", label: "Tồn kho & HSD" },
            { value: "procurement", label: "Nhập hàng & NCC" },
            { value: "staff", label: "Nhân viên & Hội viên" },
          ]}
        />
      </div>

      {/* Filters Toolbar */}
      <div className="flex flex-wrap items-center justify-between gap-3">
        {tab !== "inventory" ? (
          <div className="flex flex-wrap items-center gap-2">
            <Select
              size="sm"
              inlineLabel="Kỳ báo cáo:"
              aria-label="Chọn kỳ báo cáo"
              value={preset}
              onChange={(e) => setPreset(e.target.value as PeriodPreset)}
              options={[
                { value: "today", label: "Hôm nay" },
                { value: "7", label: "7 ngày qua" },
                { value: "30", label: "30 ngày qua" },
                { value: "90", label: "90 ngày qua" },
                { value: "month", label: "Tháng này" },
                { value: "custom", label: "Tùy chọn ngày" },
              ]}
            />
            {preset === "custom" && (
              <div className="flex items-center gap-2">
                <input
                  type="date"
                  aria-label="Từ ngày"
                  value={customFrom}
                  onChange={(e) => setCustomFrom(e.target.value)}
                  className="h-8 rounded-ui-control border border-hairline-strong bg-surface px-2.5 text-ui-callout text-ink"
                />
                <span className="text-ui-caption text-ink-3">—</span>
                <input
                  type="date"
                  aria-label="Đến ngày"
                  value={customTo}
                  onChange={(e) => setCustomTo(e.target.value)}
                  className="h-8 rounded-ui-control border border-hairline-strong bg-surface px-2.5 text-ui-callout text-ink"
                />
              </div>
            )}
          </div>
        ) : (
          <div className="flex flex-wrap items-center gap-2">
            <Select
              size="sm"
              inlineLabel="Cảnh báo HSD:"
              value={String(expDays)}
              onChange={(e) => setExpDays(Number(e.target.value))}
              options={[
                { value: "30", label: "30 ngày" },
                { value: "60", label: "60 ngày" },
                { value: "90", label: "90 ngày" },
                { value: "180", label: "180 ngày" },
              ]}
            />
            <Select
              size="sm"
              inlineLabel="Ngưỡng tồn thấp:"
              value={String(lowThreshold)}
              onChange={(e) => setLowThreshold(Number(e.target.value))}
              options={[
                { value: "20", label: "< 20" },
                { value: "50", label: "< 50" },
                { value: "100", label: "< 100" },
              ]}
            />
          </div>
        )}

        {(tab === "sales" || tab === "profit" || tab === "payments" || tab === "staff") && (
          <Switch
            checked={completedOnly}
            onChange={setCompletedOnly}
            label="Chỉ tính đơn hoàn tất"
          />
        )}
      </div>

      {loading ? (
        <UICard className="flex flex-col items-center justify-center space-y-3 py-16 text-ink-2">
          <Spinner size="lg" className="text-accent-strong" />
          <p className="text-ui-body font-medium">Đang tổng hợp báo cáo…</p>
        </UICard>
      ) : (
        <>
          {/* TAB 1: SALES */}
          {tab === "sales" && salesData && (
            <div className="space-y-5">
              <div className="grid grid-cols-1 gap-app-gap sm:grid-cols-2 lg:grid-cols-4">
                <UICard>
                  <Metric
                    label="Doanh thu thuần"
                    value={formatVnd(salesData.netRevenue)}
                    delta={
                      salesData.revenueGrowthPct !== null
                        ? `${salesData.revenueGrowthPct >= 0 ? "+" : ""}${salesData.revenueGrowthPct}%`
                        : undefined
                    }
                    trend={
                      salesData.revenueGrowthPct === null
                        ? undefined
                        : salesData.revenueGrowthPct >= 0
                        ? "up-good"
                        : "down-bad"
                    }
                    hint={`Kỳ trước: ${formatVnd(salesData.previousNetRevenue)}`}
                  />
                </UICard>
                <UICard>
                  <Metric
                    label="Doanh thu trước giảm giá"
                    value={formatVnd(salesData.grossRevenue)}
                    hint={`Giảm giá: -${formatVnd(salesData.totalDiscount)}`}
                  />
                </UICard>
                <UICard>
                  <Metric
                    label="Giá trị đơn TB (AOV)"
                    value={formatVnd(salesData.averageOrderValue)}
                    hint={`Tỷ lệ đơn gắn SĐT: ${salesData.loyaltyOrderRatePct}%`}
                  />
                </UICard>
                <UICard>
                  <Metric
                    label="Đơn hoàn tất / Chờ / Hủy"
                    value={`${salesData.completedOrders} / ${salesData.pendingOrders} / ${salesData.cancelledOrders}`}
                    hint={`${salesData.fromDate} → ${salesData.toDate}`}
                  />
                </UICard>
              </div>

              <div className="grid grid-cols-1 gap-app-gap lg:grid-cols-2">
                <UICard>
                  <UICardHeader
                    title="Doanh thu theo ngày"
                    caption={`${revenueSeries.length} ngày gần nhất`}
                  />
                  {revenueSeries.length > 0 ? (
                    <BarChart
                      data={revenueSeries.map((p) => p.revenue)}
                      labels={revenueSeries.map((p) => p.label)}
                      format={formatShortVnd}
                      height={220}
                      summary={`Biểu đồ doanh thu theo ngày trong ${revenueSeries.length} ngày gần nhất`}
                    />
                  ) : (
                    <p className="py-8 text-center text-ui-callout text-ink-2">
                      Chưa có dữ liệu doanh thu.
                    </p>
                  )}
                </UICard>

                <UICard>
                  <UICardHeader
                    title="Khung giờ cao điểm"
                    caption="Số lượng đơn hàng theo giờ (00h–23h)"
                  />
                  <BarChart
                    data={salesData.hourlyDistribution.map((h) => h.orders)}
                    labels={salesData.hourlyDistribution.map((h) =>
                      h.hour % 3 === 0 ? h.label : ""
                    )}
                    height={220}
                    summary="Biểu đồ số lượng đơn hàng theo từng khung giờ từ 00h đến 23h"
                  />
                </UICard>
              </div>

              <div className="grid grid-cols-1 gap-app-gap lg:grid-cols-2">
                <UICard>
                  <UICardHeader
                    title="Top 10 thuốc bán chạy"
                    caption="Xếp theo doanh thu trong kỳ"
                  />
                  {salesData.topMedicines.length > 0 ? (
                    <BarList
                      items={salesData.topMedicines.map((m) => ({
                        label: `${m.medicineName} (${m.soldQuantity})`,
                        value: m.revenue,
                      }))}
                      format={formatVnd}
                    />
                  ) : (
                    <p className="py-8 text-center text-ui-callout text-ink-2">
                      Chưa có giao dịch bán trong kỳ.
                    </p>
                  )}
                </UICard>

                <UICard>
                  <UICardHeader
                    title="Doanh thu theo nhóm thuốc"
                    caption="Tỷ trọng doanh thu từng danh mục"
                  />
                  {salesData.categoryBreakdown.length > 0 ? (
                    <BarList
                      items={salesData.categoryBreakdown.map((c) => ({
                        label: `${c.categoryName} (${c.sharePct}%)`,
                        value: c.revenue,
                      }))}
                      format={formatVnd}
                    />
                  ) : (
                    <p className="py-8 text-center text-ui-callout text-ink-2">
                      Chưa có dữ liệu nhóm thuốc.
                    </p>
                  )}
                </UICard>
              </div>
            </div>
          )}

          {/* TAB 2: PAYMENTS */}
          {tab === "payments" && salesData && (
            <div className="space-y-5">
              <div className="grid grid-cols-1 gap-app-gap sm:grid-cols-3">
                <UICard>
                  <Metric
                    label="Tổng tiền đã thu"
                    value={formatVnd(totalPaidAmount)}
                    hint={`${salesData.paymentBreakdown.reduce((s, p) => s + p.transactions, 0)} giao dịch PAID`}
                  />
                </UICard>
                <UICard>
                  <Metric
                    label="Đơn chưa thu đủ"
                    value={String(salesData.unpaidOrdersCount)}
                    hint={`Cần thu: ${formatVnd(salesData.unpaidAmount)}`}
                  />
                </UICard>
                <UICard>
                  <Metric
                    label="Đơn bị hủy"
                    value={String(salesData.cancelledOrders)}
                    hint={`${salesData.fromDate} → ${salesData.toDate}`}
                  />
                </UICard>
              </div>

              <div className="grid grid-cols-1 gap-app-gap lg:grid-cols-2">
                <UICard>
                  <UICardHeader
                    title="Tỷ trọng phương thức thanh toán"
                    caption="Phân tách riêng Tiền mặt, Chuyển khoản, Thẻ, Ví và VietQR PayOS"
                  />
                  {salesData.paymentBreakdown.length > 0 ? (
                    <BarList
                      items={salesData.paymentBreakdown.map((p) => ({
                        label: `${p.label} (${p.sharePct}%)`,
                        value: p.amount,
                      }))}
                      format={formatVnd}
                    />
                  ) : (
                    <EmptyState
                      icon="payments"
                      title="Chưa có giao dịch thanh toán"
                      description="Thử chọn khoảng thời gian rộng hơn."
                    />
                  )}
                </UICard>

                <UICard padded={false}>
                  <div className="border-b border-hairline px-card-ui py-3.5">
                    <h3 className="text-ui-title-3 text-ink">
                      Chi tiết thanh toán
                    </h3>
                  </div>
                  {salesData.paymentBreakdown.length === 0 ? (
                    <p className="py-10 text-center text-ui-callout text-ink-2">
                      Không có dữ liệu.
                    </p>
                  ) : (
                    <div className="lg-table__scroll">
                      <table className="lg-table">
                        <thead>
                          <tr>
                            <th scope="col">Phương thức</th>
                            <th scope="col" data-align="end">
                              Số GD
                            </th>
                            <th scope="col" data-align="end">
                              Tỷ trọng
                            </th>
                            <th scope="col" data-align="end">
                              Số tiền
                            </th>
                          </tr>
                        </thead>
                        <tbody>
                          {salesData.paymentBreakdown.map((p) => (
                            <tr key={p.method}>
                              <td className="font-medium text-ink">{p.label}</td>
                              <td data-align="end" className="tabular-nums">
                                {p.transactions}
                              </td>
                              <td data-align="end" className="tabular-nums">
                                {p.sharePct}%
                              </td>
                              <td
                                data-align="end"
                                className="font-semibold tabular-nums"
                              >
                                {formatVnd(p.amount)}
                              </td>
                            </tr>
                          ))}
                        </tbody>
                      </table>
                    </div>
                  )}
                </UICard>
              </div>
            </div>
          )}

          {/* TAB 1B: PROFIT & FINANCIALS */}
          {tab === "profit" && profitData && (
            <div className="space-y-5">
              {profitData.estimatedCostLinesCount > 0 && (
                <div className="rounded-ui-control border border-hairline-strong bg-surface-2 px-4 py-2.5 text-ui-callout text-ink-2">
                  Lưu ý: Có <strong className="text-ink">{profitData.estimatedCostLinesCount}</strong> dòng bán cũ chưa được snapshot giá vốn lúc bán nên đang tạm tính theo giá nhập gần nhất.
                </div>
              )}

              {/* 7 Core Financial Metrics */}
              <div className="grid grid-cols-1 gap-app-gap sm:grid-cols-2 lg:grid-cols-4">
                <UICard>
                  <Metric
                    label="Doanh thu thuần"
                    value={formatVnd(profitData.netRevenue)}
                    hint={`${profitData.fromDate} → ${profitData.toDate}`}
                  />
                </UICard>
                <UICard>
                  <Metric
                    label="Giá vốn hàng bán (COGS)"
                    value={formatVnd(profitData.cogs)}
                    hint="Chỉ tính phần hàng đã bán"
                  />
                </UICard>
                <UICard>
                  <Metric
                    label="Lợi nhuận gộp"
                    value={formatVnd(profitData.grossProfit)}
                    delta={
                      profitData.grossProfitGrowthPct !== null
                        ? `${profitData.grossProfitGrowthPct >= 0 ? "+" : ""}${profitData.grossProfitGrowthPct}%`
                        : undefined
                    }
                    trend={
                      profitData.grossProfitGrowthPct === null
                        ? undefined
                        : profitData.grossProfitGrowthPct >= 0
                        ? "up-good"
                        : "down-bad"
                    }
                    hint={`Biên LN gộp: ${profitData.grossMarginPct}% · Kỳ trước: ${formatVnd(profitData.previousGrossProfit)}`}
                  />
                </UICard>
                <UICard>
                  <Metric
                    label="Dòng tiền thuần (Thu − Nhập)"
                    value={formatVnd(profitData.netCashFlow)}
                    trend={profitData.netCashFlow >= 0 ? "up-good" : "down-bad"}
                    hint={`Đã thu: ${formatVnd(profitData.paidRevenue)} · Nhập: ${formatVnd(profitData.totalImportSpend)}`}
                  />
                </UICard>
              </div>

              <div className="grid grid-cols-1 gap-app-gap sm:grid-cols-3">
                <UICard>
                  <Metric
                    label="Giá trị tồn kho (theo giá vốn)"
                    value={formatVnd(profitData.inventoryValue)}
                    hint={`Còn hạn: ${formatVnd(profitData.availableInventoryValue)} · Hết hạn: ${formatVnd(profitData.expiredInventoryValue)}`}
                  />
                </UICard>
                <UICard>
                  <Metric
                    label="Giá trị thuốc sắp hết hạn"
                    value={formatVnd(profitData.expiringInventoryValue)}
                    hint={`Vốn có nguy cơ mất trong ${expDays} ngày`}
                  />
                </UICard>
                <UICard>
                  <Metric
                    label="Thiệt hại do hủy thuốc (RECALL)"
                    value={formatVnd(profitData.recallLossValue)}
                    hint={`Lợi nhuận sau thiệt hại hủy: ${formatVnd(profitData.profitAfterRecallLoss)}`}
                  />
                </UICard>
              </div>

              <p className="text-ui-caption text-ink-3">
                * Dòng tiền thuần = tiền bán đã thu (PAID) trừ tổng tiền phiếu nhập đã xác nhận (CONFIRMED) trong kỳ; chưa bao gồm chi phí vận hành (lương, mặt bằng, điện nước) và công nợ nhà cung cấp trả chậm.
              </p>

              <div className="grid grid-cols-1 gap-app-gap lg:grid-cols-2">
                <UICard>
                  <UICardHeader
                    title="Doanh thu thuần theo ngày"
                    caption={`${profitData.dailySeries.length} ngày trong kỳ`}
                  />
                  {profitData.dailySeries.length > 0 ? (
                    <BarChart
                      data={profitData.dailySeries.map((p) => p.revenue)}
                      labels={profitData.dailySeries.map((p) => p.label)}
                      format={formatShortVnd}
                      height={220}
                      summary={`Biểu đồ doanh thu thuần theo ngày trong ${profitData.dailySeries.length} ngày`}
                    />
                  ) : (
                    <p className="py-10 text-center text-ui-callout text-ink-2">
                      Chưa có dữ liệu.
                    </p>
                  )}
                </UICard>

                <UICard>
                  <UICardHeader
                    title="Lợi nhuận gộp theo ngày"
                    caption="Doanh thu thuần − Giá vốn hàng đã bán"
                  />
                  {profitData.dailySeries.length > 0 ? (
                    <BarChart
                      data={profitData.dailySeries.map((p) => Math.max(0, p.grossProfit))}
                      labels={profitData.dailySeries.map((p) => p.label)}
                      format={formatShortVnd}
                      height={220}
                      summary={`Biểu đồ lợi nhuận gộp theo ngày trong ${profitData.dailySeries.length} ngày`}
                    />
                  ) : (
                    <p className="py-10 text-center text-ui-callout text-ink-2">
                      Chưa có dữ liệu.
                    </p>
                  )}
                </UICard>
              </div>

              <div className="grid grid-cols-1 gap-app-gap lg:grid-cols-2">
                <UICard>
                  <UICardHeader
                    title="Top 10 thuốc lợi nhuận gộp cao nhất"
                    caption="Xếp theo lợi nhuận gộp (VND)"
                  />
                  {profitData.topProfitMedicines.length === 0 ? (
                    <p className="py-10 text-center text-ui-callout text-ink-2">
                      Chưa có dữ liệu bán hàng trong kỳ.
                    </p>
                  ) : (
                    <BarList
                      items={profitData.topProfitMedicines.map((m) => ({
                        key: String(m.medicineId),
                        label: `${m.medicineName} (${m.grossMarginPct}%)`,
                        value: m.grossProfit,
                      }))}
                      format={formatVnd}
                    />
                  )}
                </UICard>

                <UICard>
                  <UICardHeader
                    title="Lợi nhuận gộp theo nhóm thuốc"
                    caption="Doanh thu − Giá vốn theo danh mục"
                  />
                  {profitData.categoryProfit.length === 0 ? (
                    <p className="py-10 text-center text-ui-callout text-ink-2">
                      Chưa có dữ liệu phân nhóm.
                    </p>
                  ) : (
                    <BarList
                      items={profitData.categoryProfit.map((c) => ({
                        key: c.categoryName,
                        label: `${c.categoryName} (${c.grossMarginPct}%)`,
                        value: c.grossProfit,
                      }))}
                      format={formatVnd}
                    />
                  )}
                </UICard>
              </div>

              <UICard padded={false}>
                <div className="border-b border-hairline px-card-ui py-3.5">
                  <h3 className="text-ui-title-3 text-ink">
                    Cảnh báo bán dưới giá vốn ({profitData.belowCostItems.length})
                  </h3>
                </div>
                {profitData.belowCostItems.length === 0 ? (
                  <p className="py-10 text-center text-ui-callout text-ink-2">
                    Không có giao dịch nào bán dưới giá vốn trong kỳ.
                  </p>
                ) : (
                  <div className="lg-table__scroll">
                    <table className="lg-table">
                      <thead>
                        <tr>
                          <th scope="col">Hóa đơn</th>
                          <th scope="col">Thuốc</th>
                          <th scope="col" data-align="end">
                            Giá bán thực / ĐV gốc
                          </th>
                          <th scope="col" data-align="end">
                            Giá vốn / ĐV gốc
                          </th>
                          <th scope="col" data-align="end">
                            SL cơ sở
                          </th>
                          <th scope="col" data-align="end">
                            Chênh lệch lỗ
                          </th>
                        </tr>
                      </thead>
                      <tbody>
                        {profitData.belowCostItems.map((item, idx) => (
                          <tr key={`${item.saleId}-${item.medicineId}-${idx}`}>
                            <td className="font-mono text-ink-2">#{item.saleId}</td>
                            <td className="font-medium text-ink">{item.medicineName}</td>
                            <td data-align="end" className="tabular-nums">
                              {formatVnd(item.effectiveUnitPrice)}
                            </td>
                            <td data-align="end" className="tabular-nums">
                              {formatVnd(item.unitCost)}
                            </td>
                            <td data-align="end" className="tabular-nums">
                              {item.quantityBase}
                            </td>
                            <td data-align="end">
                              <Badge tone="danger">
                                -{formatVnd(item.lossAmount)}
                              </Badge>
                            </td>
                          </tr>
                        ))}
                      </tbody>
                    </table>
                  </div>
                )}
              </UICard>
            </div>
          )}

          {/* TAB 3: INVENTORY & EXPIRY */}
          {tab === "inventory" && invData && (
            <div className="space-y-5">
              <div className="grid grid-cols-2 gap-app-gap lg:grid-cols-4">
                <UICard>
                  <Metric
                    label="Đã hết hạn còn tồn"
                    value={String(invData.expiryBuckets.expired)}
                    hint="Cần thu hồi / hủy ngay"
                  />
                </UICard>
                <UICard>
                  <Metric
                    label="Sắp hết hạn (1–30 ngày)"
                    value={String(invData.expiryBuckets.days1To30)}
                    hint="Ưu tiên xuất FEFO"
                  />
                </UICard>
                <UICard>
                  <Metric
                    label="Cảnh báo cao (31–60 ngày)"
                    value={String(invData.expiryBuckets.days31To60)}
                    hint="Theo dõi sát"
                  />
                </UICard>
                <UICard>
                  <Metric
                    label="Cần theo dõi (61–90 ngày)"
                    value={String(invData.expiryBuckets.days61To90)}
                    hint={`Hết hàng: ${invData.outOfStockCount} · Tồn thấp: ${invData.lowStockCount}`}
                  />
                </UICard>
              </div>

              <div className="grid grid-cols-1 gap-app-gap sm:grid-cols-2 lg:grid-cols-4">
                <UICard>
                  <Metric
                    label="Tổng giá trị tồn kho"
                    value={formatVnd(invData.totalInventoryValue ?? 0)}
                    hint={`Còn hạn: ${formatVnd(invData.availableInventoryValue ?? 0)}`}
                  />
                </UICard>
                <UICard>
                  <Metric
                    label="Giá trị lô sắp hết hạn"
                    value={formatVnd(invData.expiringInventoryValue ?? 0)}
                    hint="Cần ưu tiên xuất FEFO"
                  />
                </UICard>
                <UICard>
                  <Metric
                    label="Giá trị lô đã hết hạn"
                    value={formatVnd(invData.expiredInventoryValue ?? 0)}
                    hint="Vốn tồn đọng hết hạn"
                  />
                </UICard>
                <UICard>
                  <Metric
                    label="Thiệt hại hủy (RECALL, 30 ngày)"
                    value={formatVnd(invData.movementSummary.recallLossValue ?? 0)}
                    hint={`${invData.movementSummary.recallEvents} lượt · ${invData.movementSummary.recallQuantity} ĐV gốc`}
                  />
                </UICard>
              </div>

              <div className="grid grid-cols-1 gap-app-gap sm:grid-cols-2">
                <UICard>
                  <Metric
                    label="Thu hồi / Hủy lô (30 ngày)"
                    value={`${invData.movementSummary.recallEvents} lượt`}
                    hint={`Tổng SL đã hủy: ${invData.movementSummary.recallQuantity} đơn vị gốc`}
                  />
                </UICard>
                <UICard>
                  <Metric
                    label="Kiểm kê điều chỉnh (30 ngày)"
                    value={`${invData.movementSummary.adjustEvents} lượt`}
                    hint={`Chênh lệch ròng: ${invData.movementSummary.adjustNetQuantity > 0 ? "+" : ""}${invData.movementSummary.adjustNetQuantity} đơn vị gốc`}
                  />
                </UICard>
              </div>

              <div className="grid grid-cols-1 gap-app-gap lg:grid-cols-2">
                <UICard padded={false}>
                  <div className="border-b border-hairline px-card-ui py-3.5">
                    <h3 className="text-ui-title-3 text-ink">
                      Gợi ý nhập hàng (dựa trên tốc độ bán 30 ngày)
                    </h3>
                  </div>
                  {invData.reorderSuggestions.length === 0 ? (
                    <p className="py-10 text-center text-ui-callout text-ink-2">
                      Chưa đủ dữ liệu bán để gợi ý nhập hàng.
                    </p>
                  ) : (
                    <div className="lg-table__scroll">
                      <table className="lg-table">
                        <thead>
                          <tr>
                            <th scope="col">Thuốc</th>
                            <th scope="col" data-align="end">
                              Tồn
                            </th>
                            <th scope="col" data-align="end">
                              Bán TB/ngày
                            </th>
                            <th scope="col" data-align="end">
                              Còn đủ bán
                            </th>
                          </tr>
                        </thead>
                        <tbody>
                          {invData.reorderSuggestions.map((r) => (
                            <tr key={r.medicineId}>
                              <td className="font-medium text-ink">
                                {r.medicineName}
                              </td>
                              <td data-align="end" className="tabular-nums">
                                {r.availableQuantity} {r.baseUnit}
                              </td>
                              <td data-align="end" className="tabular-nums">
                                {r.avgDailySold}
                              </td>
                              <td data-align="end">
                                <Badge
                                  tone={
                                    r.status === "CRITICAL"
                                      ? "danger"
                                      : r.status === "WARN"
                                      ? "warning"
                                      : "success"
                                  }
                                >
                                  {r.daysOfStockLeft !== null
                                    ? `${r.daysOfStockLeft} ngày`
                                    : "—"}
                                </Badge>
                              </td>
                            </tr>
                          ))}
                        </tbody>
                      </table>
                    </div>
                  )}
                </UICard>

                <UICard padded={false}>
                  <div className="border-b border-hairline px-card-ui py-3.5">
                    <h3 className="text-ui-title-3 text-ink">
                      Thuốc không phát sinh bán (30 ngày)
                    </h3>
                  </div>
                  {invData.slowMovingMedicines.length === 0 ? (
                    <p className="py-10 text-center text-ui-callout text-ink-2">
                      Không có mặt hàng tồn đọng.
                    </p>
                  ) : (
                    <div className="lg-table__scroll">
                      <table className="lg-table">
                        <thead>
                          <tr>
                            <th scope="col">Thuốc</th>
                            <th scope="col" data-align="end">
                              Tồn khả dụng
                            </th>
                            <th scope="col" data-align="end">
                              Đã bán
                            </th>
                          </tr>
                        </thead>
                        <tbody>
                          {invData.slowMovingMedicines.map((s) => (
                            <tr key={s.medicineId}>
                              <td className="font-medium text-ink">
                                {s.medicineName}
                              </td>
                              <td data-align="end" className="tabular-nums">
                                {s.availableQuantity} {s.baseUnit}
                              </td>
                              <td
                                data-align="end"
                                className="tabular-nums text-ink-3"
                              >
                                0
                              </td>
                            </tr>
                          ))}
                        </tbody>
                      </table>
                    </div>
                  )}
                </UICard>
              </div>

              <UICard padded={false}>
                <div className="border-b border-hairline px-card-ui py-3.5">
                  <h3 className="text-ui-title-3 text-ink">
                    Chi tiết lô sắp / đã hết hạn ({invData.expiringBatches.length})
                  </h3>
                </div>
                {invData.expiringBatches.length === 0 ? (
                  <p className="py-10 text-center text-ui-callout text-ink-2">
                    Không có lô nào trong ngưỡng cảnh báo.
                  </p>
                ) : (
                  <div className="lg-table__scroll">
                    <table className="lg-table">
                      <thead>
                        <tr>
                          <th scope="col">Thuốc</th>
                          <th scope="col">Số lô</th>
                          <th scope="col">HSD</th>
                          <th scope="col" data-align="end">
                            Tồn kho
                          </th>
                          <th scope="col" data-align="end">
                            Mức cảnh báo
                          </th>
                        </tr>
                      </thead>
                      <tbody>
                        {invData.expiringBatches.map((b) => {
                          const badge = getTierBadge(b.tier, b.daysUntilExpiry);
                          return (
                            <tr key={b.batchId}>
                              <td className="font-medium text-ink">
                                {b.medicineName}
                              </td>
                              <td className="font-mono text-ink-2">
                                {b.batchNumber}
                              </td>
                              <td className="tabular-nums">
                                {formatDate(b.expiryDate)}
                              </td>
                              <td data-align="end" className="tabular-nums">
                                {b.quantity} {b.baseUnit}
                              </td>
                              <td data-align="end">
                                <Badge tone={badge.tone}>
                                  {badge.label} ({b.daysUntilExpiry}d)
                                </Badge>
                              </td>
                            </tr>
                          );
                        })}
                      </tbody>
                    </table>
                  </div>
                )}
              </UICard>
            </div>
          )}

          {/* TAB 4: PROCUREMENT & SUPPLIERS */}
          {tab === "procurement" && procData && (
            <div className="space-y-5">
              <div className="grid grid-cols-1 gap-app-gap sm:grid-cols-3">
                <UICard>
                  <Metric
                    label="Tổng tiền nhập kho"
                    value={formatVnd(procData.totalImportValue)}
                    hint={`${procData.fromDate} → ${procData.toDate}`}
                  />
                </UICard>
                <UICard>
                  <Metric
                    label="Phiếu đã xác nhận"
                    value={String(procData.confirmedReceipts)}
                    hint="Đã cộng vào tồn kho"
                  />
                </UICard>
                <UICard>
                  <Metric
                    label="Phiếu nháp chờ duyệt"
                    value={String(procData.pendingReceipts)}
                    hint="Cần Quản lý xác nhận"
                  />
                </UICard>
              </div>

              <div className="grid grid-cols-1 gap-app-gap lg:grid-cols-2">
                <UICard>
                  <UICardHeader
                    title="Tỷ trọng nhập theo nhà cung cấp"
                    caption="Các phiếu đã xác nhận trong kỳ"
                  />
                  {procData.supplierBreakdown.length > 0 ? (
                    <BarList
                      items={procData.supplierBreakdown.map((s) => ({
                        label: `${s.supplierName} (${s.receiptCount} phiếu · ${s.sharePct}%)`,
                        value: s.totalAmount,
                      }))}
                      format={formatVnd}
                    />
                  ) : (
                    <p className="py-8 text-center text-ui-callout text-ink-2">
                      Chưa có phiếu nhập đã xác nhận trong kỳ.
                    </p>
                  )}
                </UICard>

                <UICard padded={false}>
                  <div className="border-b border-hairline px-card-ui py-3.5">
                    <h3 className="text-ui-title-3 text-ink">
                      Biến động giá nhập gần nhất
                    </h3>
                  </div>
                  {procData.priceChanges.length === 0 ? (
                    <p className="py-10 text-center text-ui-callout text-ink-2">
                      Chưa ghi nhận thay đổi giá nhập giữa các lần nhập.
                    </p>
                  ) : (
                    <div className="lg-table__scroll">
                      <table className="lg-table">
                        <thead>
                          <tr>
                            <th scope="col">Thuốc</th>
                            <th scope="col" data-align="end">
                              Giá cũ
                            </th>
                            <th scope="col" data-align="end">
                              Giá mới
                            </th>
                            <th scope="col" data-align="end">
                              Biến động
                            </th>
                          </tr>
                        </thead>
                        <tbody>
                          {procData.priceChanges.map((pc) => (
                            <tr key={pc.medicineId}>
                              <td>
                                <p className="font-medium text-ink">
                                  {pc.medicineName}
                                </p>
                                <p className="text-ui-caption text-ink-2">
                                  {formatDate(pc.latestDate)}
                                </p>
                              </td>
                              <td data-align="end" className="tabular-nums">
                                {formatVnd(pc.previousPrice)}
                              </td>
                              <td data-align="end" className="tabular-nums">
                                {formatVnd(pc.latestPrice)}
                              </td>
                              <td data-align="end">
                                <Badge
                                  tone={pc.changePct > 0 ? "danger" : "success"}
                                >
                                  {pc.changePct > 0 ? "+" : ""}
                                  {pc.changePct}%
                                </Badge>
                              </td>
                            </tr>
                          ))}
                        </tbody>
                      </table>
                    </div>
                  )}
                </UICard>
              </div>
            </div>
          )}

          {/* TAB 5: STAFF & LOYALTY */}
          {tab === "staff" && (
            <div className="space-y-5">
              {salesData && (
                <UICard padded={false}>
                  <div className="border-b border-hairline px-card-ui py-3.5">
                    <h3 className="text-ui-title-3 text-ink">
                      Hiệu suất & cảnh báo bất thường theo nhân viên
                    </h3>
                  </div>
                  {salesData.staffPerformance.length === 0 ? (
                    <p className="py-10 text-center text-ui-callout text-ink-2">
                      Chưa có giao dịch nhân viên trong kỳ.
                    </p>
                  ) : (
                    <div className="lg-table__scroll">
                      <table className="lg-table">
                        <thead>
                          <tr>
                            <th scope="col">Nhân viên</th>
                            <th scope="col" data-align="end">
                              Đơn bán
                            </th>
                            <th scope="col" data-align="end">
                              Đơn hủy
                            </th>
                            <th scope="col" data-align="end">
                              Giảm giá
                            </th>
                            <th scope="col" data-align="end">
                              Doanh thu thuần
                            </th>
                            <th scope="col" data-align="end">
                              AOV
                            </th>
                            <th scope="col">Cảnh báo</th>
                          </tr>
                        </thead>
                        <tbody>
                          {salesData.staffPerformance.map((st) => (
                            <tr key={st.userId}>
                              <td className="font-semibold text-ink">
                                {getStaffLabel(st.userId, st.username)}
                              </td>
                              <td data-align="end" className="tabular-nums">
                                {st.orders}
                              </td>
                              <td data-align="end" className="tabular-nums">
                                {st.cancelledOrders}
                              </td>
                              <td data-align="end" className="tabular-nums">
                                {formatVnd(st.totalDiscount)}
                              </td>
                              <td
                                data-align="end"
                                className="font-semibold tabular-nums"
                              >
                                {formatVnd(st.netRevenue)}
                              </td>
                              <td data-align="end" className="tabular-nums">
                                {formatVnd(st.averageOrderValue)}
                              </td>
                              <td>
                                {st.isAnomaly ? (
                                  <div className="flex flex-wrap gap-1">
                                    {st.anomalyReasons.map((reason) => (
                                      <Badge key={reason} tone="danger">
                                        {reason}
                                      </Badge>
                                    ))}
                                  </div>
                                ) : (
                                  <Badge tone="success">Bình thường</Badge>
                                )}
                              </td>
                            </tr>
                          ))}
                        </tbody>
                      </table>
                    </div>
                  )}
                </UICard>
              )}

              {loyaltyData && (
                <>
                  <div className="grid grid-cols-1 gap-app-gap sm:grid-cols-3">
                    <UICard>
                      <Metric
                        label="Tổng hội viên tích điểm"
                        value={String(loyaltyData.totalCustomers)}
                        hint="Đang lưu trong customers"
                      />
                    </UICard>
                    <UICard>
                      <Metric
                        label="Đã liên kết Zalo Bot"
                        value={`${loyaltyData.zaloLinkedCount} (${loyaltyData.zaloLinkedRatePct}%)`}
                        hint="Nhận thông báo điểm tự động"
                      />
                    </UICard>
                    <UICard>
                      <Metric
                        label="Tổng điểm đang lưu hành"
                        value={`${loyaltyData.totalActivePoints} điểm`}
                        hint={
                          salesData
                            ? `Tỷ lệ đơn gắn SĐT: ${salesData.loyaltyOrderRatePct}%`
                            : undefined
                        }
                      />
                    </UICard>
                  </div>

                  <UICard padded={false}>
                    <div className="border-b border-hairline px-card-ui py-3.5">
                      <h3 className="text-ui-title-3 text-ink">
                        Top 10 hội viên nhiều điểm nhất
                      </h3>
                    </div>
                    {loyaltyData.topCustomers.length === 0 ? (
                      <p className="py-10 text-center text-ui-callout text-ink-2">
                        Chưa có hội viên tích điểm.
                      </p>
                    ) : (
                      <div className="lg-table__scroll">
                        <table className="lg-table">
                          <thead>
                            <tr>
                              <th scope="col">Khách hàng</th>
                              <th scope="col">Số điện thoại</th>
                              <th scope="col">Zalo Bot</th>
                              <th scope="col" data-align="end">
                                Tổng điểm
                              </th>
                            </tr>
                          </thead>
                          <tbody>
                            {loyaltyData.topCustomers.map((c) => (
                              <tr key={c.id}>
                                <td className="font-medium text-ink">
                                  {c.fullName || "Chưa cập nhật tên"}
                                </td>
                                <td className="font-mono tabular-nums text-ink-2">
                                  {c.phone}
                                </td>
                                <td>
                                  <Badge
                                    tone={c.zaloLinked ? "success" : "neutral"}
                                  >
                                    {c.zaloLinked
                                      ? "Đã liên kết"
                                      : "Chưa liên kết"}
                                  </Badge>
                                </td>
                                <td
                                  data-align="end"
                                  className="font-semibold tabular-nums text-accent-strong"
                                >
                                  {c.totalPoints}
                                </td>
                              </tr>
                            ))}
                          </tbody>
                        </table>
                      </div>
                    )}
                  </UICard>
                </>
              )}
            </div>
          )}
        </>
      )}
    </div>
  );
}
