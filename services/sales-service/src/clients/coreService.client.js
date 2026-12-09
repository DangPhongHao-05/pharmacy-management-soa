import { env } from '../config/env.js';
import { AppError, ConflictError, NotFoundError, UpstreamError } from '../errors/AppError.js';

/**
 * Client gọi Core Service (nguồn sự thật về tồn kho / hạn dùng / trừ kho).
 *
 * Hợp đồng API được dùng:
 *   GET  /api/inventory/medicines/{medicineId}/batches?onlyInStock=true
 *        → BatchDetailDto[] (batchId, batchNumber, expiryDate, quantity, isExpired, daysUntilExpiry)
 *   GET  /api/inventory/stocks?keyword=...
 *        → MedicineStockSummaryDto[] (medicineId, medicineName, baseUnit, ...)
 *   POST /api/internal/inventory/deduct
 *        body { saleId, userId, items: [{ medicineId, batchId, quantity }] }
 *        quantity tính theo ĐƠN VỊ CƠ SỞ (srs §6.3, DeductStockItemDto của Core)
 *        → DeductStockResponseDto { saleId, success, deductedBatches }
 */

/** Core báo phiếu bán đã được trừ kho trước đó (idempotency theo SaleId). */
const ALREADY_DEDUCTED_MARKER = 'đã được xuất kho trước đó';

function buildUpstreamError(status, payload) {
  const message = payload?.message ?? `Core Service trả về HTTP ${status}.`;

  if (status === 404) {
    return new NotFoundError(message, { upstreamStatus: status });
  }

  if (status >= 500) {
    return new UpstreamError(message, {
      code: 'UPSTREAM_UNAVAILABLE',
      details: { upstreamStatus: status },
    });
  }

  // 400/409/422: Core từ chối nghiệp vụ (hết tồn, lô hết hạn, lô không thuộc thuốc...)
  return new ConflictError(message, {
    code: 'STOCK_REJECTED',
    details: { upstreamStatus: status },
  });
}

async function request(path, { method = 'GET', body, timeoutMs = env.coreServiceTimeoutMs } = {}) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeoutMs);

  try {
    const response = await fetch(`${env.coreServiceUrl}${path}`, {
      method,
      headers: body === undefined ? undefined : { 'content-type': 'application/json' },
      body: body === undefined ? undefined : JSON.stringify(body),
      signal: controller.signal,
    });

    const text = await response.text();
    let payload = null;
    if (text) {
      try {
        payload = JSON.parse(text);
      } catch {
        payload = null;
      }
    }

    if (!response.ok) {
      throw buildUpstreamError(response.status, payload);
    }

    return payload;
  } catch (error) {
    if (error instanceof AppError) throw error;

    if (error.name === 'AbortError') {
      throw new UpstreamError(`Core Service không phản hồi trong ${timeoutMs}ms.`, {
        code: 'UPSTREAM_UNAVAILABLE',
      });
    }

    throw new UpstreamError(`Không kết nối được Core Service: ${error.message}`, {
      code: 'UPSTREAM_UNAVAILABLE',
    });
  } finally {
    clearTimeout(timer);
  }
}

/**
 * Danh sách lô còn tồn của một thuốc (dùng để kiểm tra trước khi ghi nhận bán).
 * @param {number} medicineId
 * @param {{ onlyInStock?: boolean }} [options]
 * @returns {Promise<Array<{ batchId: number, batchNumber: string, expiryDate: string, quantity: number, isExpired: boolean, daysUntilExpiry: number }>>}
 */
export async function getBatchesByMedicine(medicineId, { onlyInStock = true } = {}) {
  const query = onlyInStock ? '?onlyInStock=true' : '';
  const payload = await request(`/api/inventory/medicines/${medicineId}/batches${query}`);
  return Array.isArray(payload) ? payload : [];
}

/**
 * Danh mục thuốc kèm tổng tồn (dùng để tra tên thuốc khi hóa đơn cần hiển thị).
 * @param {{ keyword?: string }} [options]
 * @returns {Promise<Array<{ medicineId: number, medicineName: string, baseUnit: string, status: string }>>}
 */
export async function listStocks({ keyword } = {}) {
  const query = keyword ? `?keyword=${encodeURIComponent(keyword)}` : '';
  const payload = await request(`/api/inventory/stocks${query}`);
  return Array.isArray(payload) ? payload : [];
}

/**
 * Trừ tồn kho cho phiếu bán khi chốt thanh toán.
 * Core đã chống trùng theo SaleId; nếu Core báo "đã được xuất kho trước đó" thì coi như
 * đã trừ thành công (an toàn cho trường hợp retry sau khi DB rollback).
 * @param {{ saleId: number, userId: number, items: Array<{ medicineId: number, batchId: number, quantity: number }> }} payload
 * @returns {Promise<{ saleId: number, success: boolean, alreadyDeducted: boolean, deductedBatches: object[] }>}
 */
export async function deductStockForSale({ saleId, userId, items }) {
  const body = {
    saleId,
    userId,
    items: items.map((item) => ({
      medicineId: item.medicineId,
      batchId: item.batchId,
      quantity: item.quantity,
    })),
  };

  const maxAttempts = Math.max(env.coreServiceRetries, 0) + 1;

  for (let attempt = 1; attempt <= maxAttempts; attempt += 1) {
    try {
      const payload = await request('/api/internal/inventory/deduct', { method: 'POST', body });
      return {
        saleId,
        success: payload?.success === true,
        alreadyDeducted: false,
        deductedBatches: payload?.deductedBatches ?? [],
      };
    } catch (error) {
      if (error instanceof ConflictError && error.message.includes(ALREADY_DEDUCTED_MARKER)) {
        return { saleId, success: true, alreadyDeducted: true, deductedBatches: [] };
      }

      // Chỉ retry lỗi kết nối/5xx; lỗi nghiệp vụ (hết tồn, hết hạn) trả về ngay.
      const isRetryable = error instanceof UpstreamError;
      if (!isRetryable || attempt === maxAttempts) throw error;
    }
  }

  throw new UpstreamError('Core Service không phản hồi sau nhiều lần thử.', {
    code: 'UPSTREAM_UNAVAILABLE',
  });
}
