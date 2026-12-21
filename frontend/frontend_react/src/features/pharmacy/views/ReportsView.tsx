import { useCallback, useEffect, useState } from "react";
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
import { Badge, Button, PageHeader, Select, Spinner } from "@/components/ui";
import { reportingApi } from "../api/reportingApi";
import type {
  InventoryReport,
  ReportSummary,
  RevenuePoint,
  TopMedicine,
} from "../types/pharmacy";
import { formatDate, formatVnd, getErrorMessage } from "../utils/format";

export function ReportsView() {
  const pushToast = useToast();
  const [tab, setTab] = useState<"revenue" | "inventory">("revenue");

  // Revenue tab state
  const [days, setDays] = useState<"7" | "14" | "30" | "90">("7");
  const [completedOnly, setCompletedOnly] = useState(false);
  const [summary, setSummary] = useState<ReportSummary | null>(null);
  const [revenue, setRevenue] = useState<RevenuePoint[]>([]);
  const [topMeds, setTopMeds] = useState<TopMedicine[]>([]);
  const [isFallback, setIsFallback] = useState(false);
  const [revLoading, setRevLoading] = useState(true);

  // Inventory tab state
  const [expDays, setExpDays] = useState(90);
  const [lowThreshold, setLowThreshold] = useState(50);
  const [invReport, setInvReport] = useState<InventoryReport | null>(null);
  const [invLoading, setInvLoading] = useState(false);

  const loadRevenue = useCallback(async () => {
    setRevLoading(true);
    try {
      const res = await reportingApi.getSummaryWithFallback({
        days: Number(days),
        completedOnly,
        expiringDays: expDays,
        lowStockThreshold: lowThreshold,
      });
      setSummary(res.summary);
      setRevenue(res.revenue);
      setTopMeds(res.topMedicines);
      setIsFallback(res.isFallback);
    } catch (err) {
      pushToast({
        title: getErrorMessage(err, "Không tải được báo cáo"),
        tone: "danger",
      });
    } finally {
      setRevLoading(false);
    }
  }, [days, completedOnly, expDays, lowThreshold, pushToast]);

  const loadInventory = useCallback(async () => {
    setInvLoading(true);
    try {
      setInvReport(
        await reportingApi.getInventoryReportWithFallback(expDays, lowThreshold)
      );
    } catch (err) {
      pushToast({
        title: getErrorMessage(err, "Không tải được báo cáo tồn kho"),
        tone: "danger",
      });
    } finally {
      setInvLoading(false);
    }
  }, [expDays, lowThreshold, pushToast]);

  useEffect(() => {
    const id = window.setTimeout(() => void loadRevenue(), 0);
    return () => window.clearTimeout(id);
  }, [loadRevenue]);

  useEffect(() => {
    if (tab !== "inventory") return;
    const id = window.setTimeout(() => void loadInventory(), 0);
    return () => window.clearTimeout(id);
  }, [tab, loadInventory]);

  return (
    <div className="space-y-5">
      <PageHeader
        title="Thống kê & Báo cáo"
        description="Phân tích doanh thu theo ngày, thuốc bán chạy và tình hình tồn kho"
        actions={
          <>
            <SegmentedControl
              aria-label="Chọn loại báo cáo"
              size="sm"
              value={tab}
              onChange={setTab}
              options={[
                { value: "revenue", label: "Doanh thu & Bán hàng" },
                { value: "inventory", label: "Báo cáo tồn kho" },
              ]}
            />
            <Button
              variant="outlined"
              size="sm"
              icon="refresh"
              onClick={() =>
                tab === "revenue" ? loadRevenue() : loadInventory()
              }
            >
              Làm mới
            </Button>
          </>
        }
      />

      {tab === "revenue" ? (
        revLoading && !summary ? (
          <UICard className="flex flex-col items-center justify-center space-y-3 py-16 text-ink-2">
            <Spinner size="lg" className="text-accent-strong" />
            <p className="text-ui-body font-medium">
              Đang tải báo cáo doanh thu…
            </p>
          </UICard>
        ) : (
          <div className="space-y-4">
            <div className="flex flex-wrap items-center justify-between gap-3">
              <SegmentedControl
                aria-label="Chọn khoảng thời gian báo cáo"
                size="sm"
                value={days}
                onChange={setDays}
                options={[
                  { value: "7", label: "7 ngày" },
                  { value: "14", label: "14 ngày" },
                  { value: "30", label: "30 ngày" },
                  { value: "90", label: "90 ngày" },
                ]}
              />
              <div className="flex flex-wrap items-center gap-3">
                {isFallback && <Badge tone="warning">Tổng hợp dự phòng</Badge>}
                <Switch
                  checked={completedOnly}
                  label="Chỉ đơn đã thanh toán"
                  onChange={setCompletedOnly}
                />
              </div>
            </div>

            <div className="grid grid-cols-1 gap-app-gap sm:grid-cols-2 xl:grid-cols-3">
              <Metric
                label="Doanh thu hôm nay"
                value={formatVnd(summary?.todayRevenue ?? 0)}
              />
              <Metric
                label="Doanh thu tháng này"
                value={formatVnd(summary?.monthRevenue ?? 0)}
              />
              <Metric
                label="Đơn bán hôm nay"
                value={String(summary?.todayOrders ?? 0)}
              />
              <Metric
                label="Tổng danh mục thuốc"
                value={String(summary?.totalMedicines ?? 0)}
              />
              <Metric
                label="Lô sắp hết hạn"
                value={String(summary?.expiringSoonCount ?? 0)}
                delta={
                  (summary?.expiringSoonCount ?? 0) > 0 ? "Cần chú ý" : "Ổn định"
                }
                trend={(summary?.expiringSoonCount ?? 0) > 0 ? "up-bad" : "flat"}
              />
              <Metric
                label="Thuốc tồn kho thấp"
                value={String(summary?.lowStockCount ?? 0)}
                delta={
                  (summary?.lowStockCount ?? 0) > 0 ? "Sắp hết" : "Đủ hàng"
                }
                trend={(summary?.lowStockCount ?? 0) > 0 ? "up-bad" : "flat"}
              />
            </div>

            <div className="grid grid-cols-1 gap-app-gap xl:grid-cols-3">
              <UICard className="xl:col-span-2">
                <UICardHeader
                  title="Doanh thu theo ngày"
                  caption={`Chuỗi ${days} ngày gần nhất (VNĐ)`}
                />
                {revenue.length > 0 ? (
                  <BarChart
                    data={revenue.map((p) => p.revenue)}
                    labels={revenue.map((p) => p.label)}
                    format={(v) =>
                      v >= 1_000_000
                        ? `${(v / 1_000_000).toFixed(1)}M`
                        : `${Math.round(v / 1000)}k`
                    }
                    summary={`Biểu đồ doanh thu ${days} ngày gần nhất`}
                  />
                ) : (
                  <p className="text-ui-callout text-ink-2">
                    Chưa có dữ liệu doanh thu.
                  </p>
                )}
              </UICard>

              <UICard>
                <UICardHeader
                  title="Thuốc bán chạy"
                  caption="Top doanh thu trong 30 ngày"
                />
                {topMeds.length > 0 ? (
                  <BarList
                    items={topMeds.map((t) => ({
                      label: t.medicineName,
                      value: t.revenue,
                    }))}
                    format={(v) => formatVnd(v)}
                  />
                ) : (
                  <p className="text-ui-callout text-ink-2">
                    Chưa có dữ liệu bán hàng.
                  </p>
                )}
              </UICard>
            </div>
          </div>
        )
      ) : (
        <div className="space-y-4">
          <div className="flex flex-wrap items-center gap-2">
            <Select
              size="sm"
              inlineLabel="Cảnh báo trước:"
              aria-label="Khoảng thời gian cảnh báo hết hạn"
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
              inlineLabel="Ngưỡng tồn:"
              aria-label="Ngưỡng tồn kho thấp"
              value={String(lowThreshold)}
              onChange={(e) => setLowThreshold(Number(e.target.value))}
              options={[
                { value: "20", label: "< 20 đơn vị" },
                { value: "50", label: "< 50 đơn vị" },
                { value: "100", label: "< 100 đơn vị" },
              ]}
            />
          </div>

          {invLoading && !invReport ? (
            <UICard className="flex flex-col items-center justify-center space-y-3 py-16 text-ink-2">
              <Spinner size="lg" className="text-accent-strong" />
              <p className="text-ui-body font-medium">
                Đang tải báo cáo tồn kho…
              </p>
            </UICard>
          ) : (
            invReport && (
              <>
                <div className="grid grid-cols-1 gap-app-gap sm:grid-cols-3">
                  <Metric
                    label="Tổng số thuốc"
                    value={String(invReport.totalMedicines)}
                  />
                  <Metric
                    label="Lô sắp hết hạn"
                    value={String(invReport.expiringSoonCount)}
                    delta={
                      invReport.expiringSoonCount > 0 ? "Cần xử lý" : "Ổn định"
                    }
                    trend={invReport.expiringSoonCount > 0 ? "up-bad" : "flat"}
                  />
                  <Metric
                    label="Thuốc tồn kho thấp"
                    value={String(invReport.lowStockCount)}
                    delta={invReport.lowStockCount > 0 ? "Sắp hết" : "Đủ hàng"}
                    trend={invReport.lowStockCount > 0 ? "up-bad" : "flat"}
                  />
                </div>

                <UICard padded={false}>
                  <div className="border-b border-hairline px-card-ui py-3.5">
                    <UICardHeader
                      title="Danh sách lô sắp hết hạn"
                      caption="Dữ liệu từ /api/report/inventory"
                      className="mb-0"
                    />
                  </div>
                  {invReport.expiringBatches.length === 0 ? (
                    <p className="px-card-ui py-6 text-ui-callout text-ink-2">
                      Không có lô thuốc sắp hết hạn.
                    </p>
                  ) : (
                    <>
                      <div className="hidden md:block lg-table__scroll">
                        <table className="lg-table">
                          <caption className="sr-only">
                            Danh sách lô thuốc sắp hết hạn
                          </caption>
                          <thead>
                            <tr>
                              <th scope="col">Thuốc</th>
                              <th scope="col">Số Lô</th>
                              <th scope="col">HSD</th>
                              <th scope="col" data-align="end">
                                Tồn Kho
                              </th>
                              <th scope="col">Trạng Thái</th>
                            </tr>
                          </thead>
                          <tbody>
                            {invReport.expiringBatches.map((b) => (
                              <tr key={b.batchId}>
                                <td className="font-semibold text-ink">
                                  {b.medicineName}
                                </td>
                                <td className="text-ink-2">{b.batchNumber}</td>
                                <td className="tabular-nums text-ink-2">
                                  {formatDate(b.expiryDate)}
                                </td>
                                <td data-align="end" className="tabular-nums">
                                  {b.quantity} {b.baseUnit}
                                </td>
                                <td>
                                  <Badge
                                    tone={
                                      b.daysUntilExpiry <= 0
                                        ? "danger"
                                        : "warning"
                                    }
                                  >
                                    {b.daysUntilExpiry <= 0
                                      ? "Đã hết hạn"
                                      : `Còn ${b.daysUntilExpiry} ngày`}
                                  </Badge>
                                </td>
                              </tr>
                            ))}
                          </tbody>
                        </table>
                      </div>

                      <div className="divide-y divide-hairline md:hidden">
                        {invReport.expiringBatches.map((b) => (
                          <div key={b.batchId} className="space-y-1.5 p-card-ui">
                            <div className="flex items-center justify-between gap-2">
                              <span className="text-ui-headline text-ink">
                                {b.medicineName}
                              </span>
                              <Badge
                                tone={
                                  b.daysUntilExpiry <= 0 ? "danger" : "warning"
                                }
                              >
                                {b.daysUntilExpiry <= 0
                                  ? "Đã hết hạn"
                                  : `Còn ${b.daysUntilExpiry} ngày`}
                              </Badge>
                            </div>
                            <p className="text-ui-caption tabular-nums text-ink-2">
                              Lô {b.batchNumber} · HSD {formatDate(b.expiryDate)}{" "}
                              · Tồn {b.quantity} {b.baseUnit}
                            </p>
                          </div>
                        ))}
                      </div>
                    </>
                  )}
                </UICard>

                <UICard padded={false}>
                  <div className="border-b border-hairline px-card-ui py-3.5">
                    <UICardHeader
                      title="Danh sách thuốc tồn kho thấp"
                      caption="Cần lập phiếu nhập bổ sung"
                      className="mb-0"
                    />
                  </div>
                  {invReport.lowStockItems.length === 0 ? (
                    <p className="px-card-ui py-6 text-ui-callout text-ink-2">
                      Tất cả thuốc đều đạt định mức tồn kho.
                    </p>
                  ) : (
                    <>
                      <div className="hidden md:block lg-table__scroll">
                        <table className="lg-table">
                          <caption className="sr-only">
                            Danh sách thuốc tồn kho thấp
                          </caption>
                          <thead>
                            <tr>
                              <th scope="col">Thuốc</th>
                              <th scope="col" data-align="end">
                                Khả Dụng
                              </th>
                              <th scope="col" data-align="end">
                                Ngưỡng
                              </th>
                            </tr>
                          </thead>
                          <tbody>
                            {invReport.lowStockItems.map((it) => (
                              <tr key={it.medicineId}>
                                <td className="font-semibold text-ink">
                                  {it.medicineName}
                                </td>
                                <td
                                  data-align="end"
                                  className="font-semibold tabular-nums text-danger-text"
                                >
                                  {it.availableQuantity} {it.baseUnit}
                                </td>
                                <td
                                  data-align="end"
                                  className="tabular-nums text-ink-2"
                                >
                                  {it.threshold}
                                </td>
                              </tr>
                            ))}
                          </tbody>
                        </table>
                      </div>

                      <div className="divide-y divide-hairline md:hidden">
                        {invReport.lowStockItems.map((it) => (
                          <div
                            key={it.medicineId}
                            className="flex items-center justify-between gap-2 p-card-ui"
                          >
                            <span className="text-ui-headline text-ink">
                              {it.medicineName}
                            </span>
                            <span className="text-ui-callout font-semibold tabular-nums text-danger-text">
                              {it.availableQuantity}/{it.threshold} {it.baseUnit}
                            </span>
                          </div>
                        ))}
                      </div>
                    </>
                  )}
                </UICard>
              </>
            )
          )}
        </div>
      )}
    </div>
  );
}
