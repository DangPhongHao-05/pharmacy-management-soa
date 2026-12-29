import { HttpService } from "@/services/http/HttpService";
import type {
  CustomerDetail,
  CustomerLoyalty,
  CustomersPage,
  CustomerZaloOtpResponse,
  InvoiceInfo,
  InvoicePayload,
  LoyaltyAwardSummary,
  PaymentMethod,
  PaymentRecord,
  PayosIntent,
  PointTransaction,
  PointTransactionsPage,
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
    redeemPoints?: number;
    customerPhone?: string;
    customerName?: string;
  }): Promise<SaleOrder> {
    return HttpService.post<SaleOrder>("/api/sale/sales", body);
  },

  cancelSale(saleId: number): Promise<SaleOrder> {
    return HttpService.post<SaleOrder>(`/api/sale/sales/${saleId}/cancel`);
  },

  refundSale(saleId: number, reason?: string): Promise<SaleOrder> {
    return HttpService.post<SaleOrder>(
      `/api/sale/sales/${saleId}/refund`,
      reason ? { reason } : undefined
    );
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
  ): Promise<{
    payment: PaymentRecord;
    sale: SaleOrder;
    invoice?: InvoiceInfo | null;
    loyalty?: LoyaltyAwardSummary | null;
  }> {
    return HttpService.post<{
      payment: PaymentRecord;
      sale: SaleOrder;
      invoice?: InvoiceInfo | null;
      loyalty?: LoyaltyAwardSummary | null;
    }>(`/api/sale/sales/${saleId}/payments`, body);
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

  listCustomers(params?: {
    limit?: number;
    offset?: number;
    phone?: string;
    search?: string;
  }): Promise<CustomersPage> {
    return HttpService.get<CustomersPage>("/api/sale/customers", { params });
  },

  createCustomer(body: {
    phone: string;
    fullName?: string;
  }): Promise<CustomerLoyalty> {
    return HttpService.post<CustomerLoyalty>("/api/sale/customers", body);
  },

  getCustomer(
    customerId: string,
    params?: { limit?: number; offset?: number }
  ): Promise<CustomerDetail> {
    return HttpService.get<CustomerDetail>(
      `/api/sale/customers/${customerId}`,
      { params }
    );
  },

  listCustomerPoints(
    customerId: string,
    params?: { limit?: number; offset?: number }
  ): Promise<PointTransactionsPage> {
    return HttpService.get<PointTransactionsPage>(
      `/api/sale/customers/${customerId}/points`,
      { params }
    );
  },

  redeemCustomerPoints(
    customerId: string,
    body: { points: number; saleId?: number | string; note?: string }
  ): Promise<{ customer: CustomerLoyalty; transaction: PointTransaction }> {
    return HttpService.post<{
      customer: CustomerLoyalty;
      transaction: PointTransaction;
    }>(`/api/sale/customers/${customerId}/points/redeem`, body);
  },

  adjustCustomerPoints(
    customerId: string,
    body: { pointsChange: number; note: string }
  ): Promise<{ customer: CustomerLoyalty; transaction: PointTransaction }> {
    return HttpService.post<{
      customer: CustomerLoyalty;
      transaction: PointTransaction;
    }>(`/api/sale/customers/${customerId}/points/adjust`, body);
  },

  getCustomerZaloOtp(customerId: string): Promise<CustomerZaloOtpResponse> {
    return HttpService.get<CustomerZaloOtpResponse>(
      `/api/sale/customers/${customerId}/zalo-otp`
    );
  },

  issueCustomerZaloOtp(customerId: string): Promise<CustomerZaloOtpResponse> {
    return HttpService.post<CustomerZaloOtpResponse>(
      `/api/sale/customers/${customerId}/zalo-otp`
    );
  },
};
