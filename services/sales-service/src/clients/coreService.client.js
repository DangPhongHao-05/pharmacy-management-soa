import path from "node:path";
import { fileURLToPath } from "node:url";
import grpc from "@grpc/grpc-js";
import protoLoader from "@grpc/proto-loader";
import { env } from "../config/env.js";
import {
  AppError,
  ConflictError,
  NotFoundError,
  UpstreamError,
} from "../errors/AppError.js";

const ALREADY_DEDUCTED_MARKER = "đã được xuất kho trước đó";

// 1. Khởi tạo gRPC Client trỏ tới cổng 5001 của Core Service
const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const PROTO_PATH = path.resolve(__dirname, "../protos/inventory.proto");

const packageDefinition = protoLoader.loadSync(PROTO_PATH, {
  keepCase: false, // Tự động đổi snake_case sang camelCase
  longs: Number,
  defaults: true,
});
const inventoryProto = grpc.loadPackageDefinition(packageDefinition).inventory;

const grpcClient = new inventoryProto.InventoryGrpc(
  env.coreGrpcUrl,
  grpc.credentials.createInsecure(),
);

// 2. Các hàm xử lý REST (giữ nguyên cho GET danh mục & lô thuốc)
function buildUpstreamError(status, payload) {
  const message = payload?.message ?? `Core Service trả về HTTP ${status}.`;

  if (status === 404) {
    return new NotFoundError(message, { upstreamStatus: status });
  }

  if (status >= 500) {
    return new UpstreamError(message, {
      code: "UPSTREAM_UNAVAILABLE",
      details: { upstreamStatus: status },
    });
  }

  return new ConflictError(message, {
    code: "STOCK_REJECTED",
    details: { upstreamStatus: status },
  });
}

async function request(
  path,
  { method = "GET", body, timeoutMs = env.coreServiceTimeoutMs } = {},
) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeoutMs);

  try {
    const response = await fetch(`${env.coreServiceUrl}${path}`, {
      method,
      headers:
        body === undefined ? undefined : { "content-type": "application/json" },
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

    if (error.name === "AbortError") {
      throw new UpstreamError(
        `Core Service không phản hồi trong ${timeoutMs}ms.`,
        {
          code: "UPSTREAM_UNAVAILABLE",
        },
      );
    }

    throw new UpstreamError(
      `Không kết nối được Core Service: ${error.message}`,
      {
        code: "UPSTREAM_UNAVAILABLE",
      },
    );
  } finally {
    clearTimeout(timer);
  }
}

export async function getBatchesByMedicine(
  medicineId,
  { onlyInStock = true } = {},
) {
  const query = onlyInStock ? "?onlyInStock=true" : "";
  const payload = await request(
    `/api/core/inventory/medicines/${medicineId}/batches${query}`,
  );
  return Array.isArray(payload) ? payload : [];
}

export async function listStocks({ keyword } = {}) {
  const query = keyword ? `?keyword=${encodeURIComponent(keyword)}` : "";
  const payload = await request(`/api/core/inventory/stocks${query}`);
  return Array.isArray(payload) ? payload : [];
}

export async function listMedicines() {
  const payload = await request('/api/core/medicines');
  return Array.isArray(payload) ? payload : [];
}

// 3. Hàm gọi gRPC cho nghiệp vụ trừ tồn kho
function callDeductStockGrpc(grpcRequest, timeoutMs) {
  return new Promise((resolve, reject) => {
    const deadline = new Date(Date.now() + timeoutMs);

    grpcClient.DeductStockForSale(
      grpcRequest,
      { deadline },
      (error, response) => {
        if (error) {
          if (error.code === grpc.status.FAILED_PRECONDITION) {
            return reject(
              new ConflictError(error.details, {
                code: "STOCK_REJECTED",
                details: { grpcCode: error.code },
              }),
            );
          }

          if (error.code === grpc.status.DEADLINE_EXCEEDED) {
            return reject(
              new UpstreamError(
                `Core Service (gRPC) không phản hồi trong ${timeoutMs}ms.`,
                {
                  code: "UPSTREAM_UNAVAILABLE",
                },
              ),
            );
          }

          return reject(
            new UpstreamError(
              `Lỗi gRPC Core Service: ${error.details || error.message}`,
              {
                code: "UPSTREAM_UNAVAILABLE",
              },
            ),
          );
        }

        resolve(response);
      },
    );
  });
}

/**
 * Đóng kênh gRPC (dùng khi tắt service và trong test để giải phóng socket).
 */
export function closeCoreClient() {
  grpcClient.close();
}

export async function deductStockForSale({ saleId, userId, items }) {
  const grpcRequest = {
    saleId,
    userId,
    items: items.map((item) => ({
      medicineId: item.medicineId,
      batchId: item.batchId ?? 0,
      quantity: item.quantity,
    })),
  };

  const maxAttempts = Math.max(env.coreServiceRetries, 0) + 1;

  for (let attempt = 1; attempt <= maxAttempts; attempt += 1) {
    try {
      const payload = await callDeductStockGrpc(
        grpcRequest,
        env.coreServiceTimeoutMs,
      );
      return {
        saleId,
        success: payload?.success === true,
        alreadyDeducted: false,
        deductedBatches: payload?.deductedBatches ?? [],
      };
    } catch (error) {
      if (
        error instanceof ConflictError &&
        error.message.includes(ALREADY_DEDUCTED_MARKER)
      ) {
        return {
          saleId,
          success: true,
          alreadyDeducted: true,
          deductedBatches: [],
        };
      }

      const isRetryable = error instanceof UpstreamError;
      if (!isRetryable || attempt === maxAttempts) throw error;
    }
  }

  throw new UpstreamError("Core Service không phản hồi sau nhiều lần thử.", {
    code: "UPSTREAM_UNAVAILABLE",
  });
}
