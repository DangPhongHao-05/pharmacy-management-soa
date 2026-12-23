import { HttpService } from "@/services/http/HttpService";
import type {
  BatchDetail,
  CreateImportPayload,
  ExpiryAlertBatch,
  ImportReceipt,
  LowStockAlert,
  MedicineCatalog,
  MedicineCategory,
  MedicineStockSummary,
  MedicineUnit,
  StockMovement,
  Supplier,
  UnitConversionResult,
} from "../types/pharmacy";

export const coreApi = {
  // Categories
  getCategories(): Promise<MedicineCategory[]> {
    return HttpService.get<MedicineCategory[]>("/api/core/MedicineCategories");
  },
  createCategory(body: { name: string; slug: string }): Promise<MedicineCategory> {
    return HttpService.post<MedicineCategory>("/api/core/MedicineCategories", body);
  },
  updateCategory(id: number, body: { name: string; slug: string }): Promise<MedicineCategory> {
    return HttpService.put<MedicineCategory>(`/api/core/MedicineCategories/${id}`, body);
  },
  deleteCategory(id: number): Promise<{ message: string }> {
    return HttpService.delete<{ message: string }>(`/api/core/MedicineCategories/${id}`);
  },

  // Medicines
  getMedicines(params?: {
    category_id?: number;
    status?: string;
    name?: string;
  }): Promise<MedicineCatalog[]> {
    return HttpService.get<MedicineCatalog[]>("/api/core/medicines", { params });
  },
  createMedicine(body: {
    categoryId: number;
    name: string;
    baseUnit: string;
    salePrice: number;
    imageUrl?: string | null;
  }): Promise<MedicineCatalog> {
    return HttpService.post<MedicineCatalog>("/api/core/medicines", body);
  },
  updateMedicine(
    id: number,
    body: {
      categoryId: number;
      name: string;
      baseUnit: string;
      salePrice: number;
      imageUrl?: string | null;
    }
  ): Promise<MedicineCatalog> {
    return HttpService.put<MedicineCatalog>(`/api/core/medicines/${id}`, body);
  },
  toggleMedicineStatus(id: number): Promise<MedicineCatalog> {
    return HttpService.patch<MedicineCatalog>(`/api/core/medicines/${id}/toggle-status`);
  },

  // Unit conversions
  getUnitConversions(medicineId: number): Promise<MedicineUnit[]> {
    return HttpService.get<MedicineUnit[]>(`/api/core/UnitConversion/${medicineId}`);
  },
  createUnitConversion(body: {
    medicineId: number;
    unitName: string;
    factor: number;
  }): Promise<MedicineUnit> {
    return HttpService.post<MedicineUnit>("/api/core/UnitConversion", body);
  },
  updateUnitConversion(
    id: number,
    body: { medicineId: number; unitName: string; factor: number }
  ): Promise<MedicineUnit> {
    return HttpService.put<MedicineUnit>(`/api/core/UnitConversion/${id}`, body);
  },
  deleteUnitConversion(id: number): Promise<{ message: string }> {
    return HttpService.delete<{ message: string }>(`/api/core/UnitConversion/${id}`);
  },
  convertUnit(body: {
    medicineId: number;
    unitName: string;
    quantity: number;
  }): Promise<UnitConversionResult> {
    return HttpService.post<UnitConversionResult>("/api/core/UnitConversion/convert", body);
  },

  // Suppliers
  getSuppliers(): Promise<Supplier[]> {
    return HttpService.get<Supplier[]>("/api/core/Supplier");
  },
  createSupplier(body: {
    name: string;
    phone?: string;
    address?: string;
  }): Promise<Supplier> {
    return HttpService.post<Supplier>("/api/core/Supplier", body);
  },
  updateSupplier(
    id: number,
    body: { name: string; phone?: string; address?: string }
  ): Promise<Supplier> {
    return HttpService.put<Supplier>(`/api/core/Supplier/${id}`, body);
  },
  deleteSupplier(id: number): Promise<{ message: string }> {
    return HttpService.delete<{ message: string }>(`/api/core/Supplier/${id}`);
  },

  // Import receipts
  getImportReceipts(params?: {
    supplierId?: number;
    status?: string;
  }): Promise<ImportReceipt[]> {
    return HttpService.get<ImportReceipt[]>("/api/core/import-receipts", { params });
  },
  getImportReceiptById(id: number): Promise<ImportReceipt> {
    return HttpService.get<ImportReceipt>(`/api/core/import-receipts/${id}`);
  },
  createImportReceipt(body: CreateImportPayload): Promise<ImportReceipt> {
    return HttpService.post<ImportReceipt>("/api/core/import-receipts", body);
  },
  updateImportReceipt(id: number, body: CreateImportPayload): Promise<ImportReceipt> {
    return HttpService.put<ImportReceipt>(`/api/core/import-receipts/${id}`, body);
  },
  confirmImportReceipt(id: number): Promise<{ message: string }> {
    return HttpService.post<{ message: string }>(`/api/core/import-receipts/${id}/confirm`);
  },
  deleteImportReceipt(id: number): Promise<void> {
    return HttpService.delete<void>(`/api/core/import-receipts/${id}`);
  },

  // Inventory
  getStocks(params?: {
    keyword?: string;
    categoryId?: number;
  }): Promise<MedicineStockSummary[]> {
    return HttpService.get<MedicineStockSummary[]>("/api/core/inventory/stocks", { params });
  },
  getMedicineBatches(medicineId: number, onlyInStock = true): Promise<BatchDetail[]> {
    return HttpService.get<BatchDetail[]>(
      `/api/core/inventory/medicines/${medicineId}/batches`,
      { params: { onlyInStock } }
    );
  },
  getExpiringAlerts(days = 90): Promise<ExpiryAlertBatch[]> {
    return HttpService.get<ExpiryAlertBatch[]>("/api/core/inventory/alerts/expiring", {
      params: { days },
    });
  },
  getLowStockAlerts(threshold = 50): Promise<LowStockAlert[]> {
    return HttpService.get<LowStockAlert[]>("/api/core/inventory/alerts/low-stock", {
      params: { threshold },
    });
  },
  adjustStock(body: {
    batchId: number;
    movementType: "ADJUST" | "RECALL";
    quantityChange: number;
    reason?: string;
  }): Promise<{ newQuantity: number }> {
    return HttpService.post<{ newQuantity: number }>(
      "/api/core/inventory/adjustments",
      body
    );
  },
  getStockMovements(params?: {
    medicineId?: number;
    batchId?: number;
    movementType?: string;
    fromDate?: string;
    toDate?: string;
  }): Promise<StockMovement[]> {
    return HttpService.get<StockMovement[]>("/api/core/inventory/movements", { params });
  },
};
