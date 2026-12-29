import { HttpService } from "@/services/http/HttpService";
import { coreApi } from "./coreApi";
import { salesApi } from "./salesApi";
import type {
  InventoryAnalytics,
  InventoryReport,
  LoyaltyAnalytics,
  ProcurementAnalytics,
  ProfitAnalytics,
  ReportHealthInfo,
  ReportSummary,
  RevenuePoint,
  SalesAnalytics,
  TopMedicine,
} from "../types/pharmacy";

export const reportingApi = {
  getHealth(): Promise<ReportHealthInfo> {
    return HttpService.get<ReportHealthInfo>("/api/report/health");
  },

  getSummary(params?: {
    expiringDays?: number;
    lowStockThreshold?: number;
    completedOnly?: boolean;
  }): Promise<ReportSummary> {
    return HttpService.get<ReportSummary>("/api/report/summary", { params });
  },

  getRevenue(params?: {
    days?: number;
    fromDate?: string;
    toDate?: string;
    completedOnly?: boolean;
  }): Promise<RevenuePoint[]> {
    return HttpService.get<RevenuePoint[]>("/api/report/revenue", { params });
  },

  getTopMedicines(params?: {
    limit?: number;
    days?: number;
    completedOnly?: boolean;
  }): Promise<TopMedicine[]> {
    return HttpService.get<TopMedicine[]>("/api/report/top-medicines", { params });
  },

  getInventoryReport(params?: {
    expiringDays?: number;
    lowStockThreshold?: number;
  }): Promise<InventoryReport> {
    return HttpService.get<InventoryReport>("/api/report/inventory", { params });
  },

  getSalesAnalytics(params?: {
    days?: number;
    fromDate?: string;
    toDate?: string;
    completedOnly?: boolean;
  }): Promise<SalesAnalytics> {
    return HttpService.get<SalesAnalytics>("/api/report/sales-analytics", {
      params,
    });
  },

  getInventoryAnalytics(params?: {
    expiringDays?: number;
    lowStockThreshold?: number;
    salesWindowDays?: number;
  }): Promise<InventoryAnalytics> {
    return HttpService.get<InventoryAnalytics>(
      "/api/report/inventory-analytics",
      { params }
    );
  },

  getProcurementAnalytics(params?: {
    days?: number;
    fromDate?: string;
    toDate?: string;
  }): Promise<ProcurementAnalytics> {
    return HttpService.get<ProcurementAnalytics>(
      "/api/report/procurement-analytics",
      { params }
    );
  },

  getLoyaltyAnalytics(): Promise<LoyaltyAnalytics> {
    return HttpService.get<LoyaltyAnalytics>("/api/report/loyalty-analytics");
  },

  getProfitAnalytics(params?: {
    days?: number;
    fromDate?: string;
    toDate?: string;
    completedOnly?: boolean;
    expiringDays?: number;
  }): Promise<ProfitAnalytics> {
    return HttpService.get<ProfitAnalytics>("/api/report/profit-analytics", {
      params,
    });
  },

  async getSummaryWithFallback(options?: {
    days?: number;
    completedOnly?: boolean;
    expiringDays?: number;
    lowStockThreshold?: number;
    topLimit?: number;
  }): Promise<{
    summary: ReportSummary;
    revenue: RevenuePoint[];
    topMedicines: TopMedicine[];
    isFallback: boolean;
  }> {
    const days = options?.days ?? 7;
    const completedOnly = options?.completedOnly ?? true;
    const expiringDays = options?.expiringDays ?? 90;
    const lowStockThreshold = options?.lowStockThreshold ?? 50;
    const topLimit = options?.topLimit ?? 5;

    try {
      const [summary, revenue, topMedicines] = await Promise.all([
        this.getSummary({ expiringDays, lowStockThreshold, completedOnly }),
        this.getRevenue({ days, completedOnly }),
        this.getTopMedicines({ limit: topLimit, days: 30, completedOnly }),
      ]);
      return { summary, revenue, topMedicines, isFallback: false };
    } catch {
      const [stocks, expiring, lowStock, salesPage, imports] = await Promise.all([
        coreApi.getStocks().catch(() => []),
        coreApi.getExpiringAlerts(expiringDays).catch(() => []),
        coreApi.getLowStockAlerts(lowStockThreshold).catch(() => []),
        salesApi.listSales({ limit: 100 }).catch(() => ({ items: [], total: 0, limit: 100, offset: 0 })),
        coreApi.getImportReceipts().catch(() => []),
      ]);

      const now = new Date();
      const isCounted = (s: { status: string }) => {
        if (s.status === "CANCELLED") return false;
        if (completedOnly && s.status !== "COMPLETED") return false;
        return true;
      };

      let todayRevenue = 0;
      let monthRevenue = 0;
      let todayOrders = 0;

      for (const s of salesPage.items) {
        if (!isCounted(s)) continue;
        const d = new Date(s.createdAt);
        if (d.getFullYear() === now.getFullYear() && d.getMonth() === now.getMonth()) {
          monthRevenue += s.totalPrice;
          if (d.getDate() === now.getDate()) {
            todayRevenue += s.totalPrice;
            todayOrders += 1;
          }
        }
      }

      const revenue: RevenuePoint[] = [];
      for (let i = days - 1; i >= 0; i--) {
        const day = new Date(now);
        day.setDate(now.getDate() - i);
        const dayRev = salesPage.items
          .filter((s) => {
            if (!isCounted(s)) return false;
            const sd = new Date(s.createdAt);
            return (
              sd.getFullYear() === day.getFullYear() &&
              sd.getMonth() === day.getMonth() &&
              sd.getDate() === day.getDate()
            );
          })
          .reduce((acc, s) => acc + s.totalPrice, 0);
        const dayImp = imports
          .filter((r) => {
            if (r.status !== "CONFIRMED") return false;
            const rd = new Date(r.createdAt);
            return (
              rd.getFullYear() === day.getFullYear() &&
              rd.getMonth() === day.getMonth() &&
              rd.getDate() === day.getDate()
            );
          })
          .reduce((acc, r) => acc + r.totalAmount, 0);
        revenue.push({
          label: `${day.getDate()}/${day.getMonth() + 1}`,
          revenue: dayRev,
          importCost: dayImp,
        });
      }

      const topMap = new Map<string, { qty: number; rev: number }>();
      for (const s of salesPage.items) {
        if (!isCounted(s) || !s.details) continue;
        for (const d of s.details) {
          const name = d.medicineName || `Thuốc #${d.medicineId}`;
          const prev = topMap.get(name) ?? { qty: 0, rev: 0 };
          topMap.set(name, { qty: prev.qty + d.quantityBase, rev: prev.rev + d.lineTotal });
        }
      }
      const topMedicines: TopMedicine[] = Array.from(topMap.entries())
        .map(([medicineName, v]) => ({
          medicineName,
          soldQuantity: v.qty,
          revenue: v.rev,
        }))
        .sort((a, b) => b.revenue - a.revenue)
        .slice(0, topLimit);

      return {
        summary: {
          todayRevenue,
          monthRevenue,
          todayOrders,
          totalMedicines: stocks.length,
          expiringSoonCount: expiring.length,
          lowStockCount: lowStock.length,
        },
        revenue,
        topMedicines,
        isFallback: true,
      };
    }
  },

  async getInventoryReportWithFallback(
    expiringDays = 90,
    lowStockThreshold = 50
  ): Promise<InventoryReport> {
    try {
      return await this.getInventoryReport({ expiringDays, lowStockThreshold });
    } catch {
      const [stocks, expiringBatches, lowStockItems] = await Promise.all([
        coreApi.getStocks().catch(() => []),
        coreApi.getExpiringAlerts(expiringDays).catch(() => []),
        coreApi.getLowStockAlerts(lowStockThreshold).catch(() => []),
      ]);
      return {
        totalMedicines: stocks.length,
        expiringSoonCount: expiringBatches.length,
        lowStockCount: lowStockItems.length,
        expiringBatches,
        lowStockItems,
      };
    }
  },
};
