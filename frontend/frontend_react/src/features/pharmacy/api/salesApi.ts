import { HttpService } from "@/services/http/HttpService";
import type {
  InvoicePayload,
  PaymentMethod,
  PaymentRecord,
  PayosIntent,
  SaleOrder,
  SalesPage,
} from "../types/pharmacy";

export const salesApi = {
  listSales(params?: {
    limit?: number;
    offset?: number;
    status?: string;
    paymentStatus?: string;
    fromDate?: string;
    toDate?: string;
  }): Promise<SalesPage> {
    return HttpService.get<SalesPage>("/api/sale/sales", { params });
  },

  getSale(saleId: number): Promise<SaleOrder> {
    return HttpService.get<SaleOrder>(`/api/sale/sales/${saleId}`);
  },

  createSale(body: {
    items: Array<{
      medicineId: number;
      batchId: number;
      medicineName?: string;
      medicineUnitId?: number;
      unitName?: string;
      conversionFactor?: number;
      quantity: number;
      unitPrice: number;
    }>;
    discountAmount?: number;
  }): Promise<SaleOrder> {
    return HttpService.post<SaleOrder>("/api/sale/sales", body);
  },

  cancelSale(saleId: number): Promise<SaleOrder> {
    return HttpService.post<SaleOrder>(`/api/sale/sales/${saleId}/cancel`);
  },

  getInvoice(saleId: number): Promise<InvoicePayload> {
    return HttpService.get<InvoicePayload>(`/api/sale/sales/${saleId}/invoice`);
  },

  getSalePayments(saleId: number): Promise<{ saleId: number; total: number; items: PaymentRecord[] }> {
    return HttpService.get<{ saleId: number; total: number; items: PaymentRecord[] }>(
      `/api/sale/sales/${saleId}/payments`
    );
  },

  createPayment(
    saleId: number,
    body: {
      method: Exclude<PaymentMethod, "PAYOS">;
      amount: number;
      transactionReference?: string;
      cashReceived?: number;
    }
  ): Promise<{ payment: PaymentRecord; sale: SaleOrder }> {
    return HttpService.post<{ payment: PaymentRecord; sale: SaleOrder }>(
      `/api/sale/sales/${saleId}/payments`,
      body
    );
  },

  createPayosPayment(saleId: number): Promise<PayosIntent> {
    return HttpService.post<PayosIntent>(`/api/sale/sales/${saleId}/payments/payos`);
  },

  getPayosStatus(saleId: number, intentId: number): Promise<PayosIntent> {
    return HttpService.get<PayosIntent>(
      `/api/sale/sales/${saleId}/payments/payos/${intentId}`
    );
  },

  cancelPayosPayment(
    saleId: number,
    intentId: number,
    cancellationReason?: string
  ): Promise<PayosIntent> {
    return HttpService.post<PayosIntent>(
      `/api/sale/sales/${saleId}/payments/payos/${intentId}/cancel`,
      cancellationReason ? { cancellationReason } : undefined
    );
  },
};
