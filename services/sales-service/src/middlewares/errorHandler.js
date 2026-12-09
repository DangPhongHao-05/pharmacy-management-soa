import { AppError } from '../errors/AppError.js';

/** Mã lỗi PostgreSQL → response HTTP tương ứng. */
const PG_ERROR_MAP = {
  23505: { statusCode: 409, code: 'DUPLICATE_RECORD', message: 'Dữ liệu đã tồn tại (vi phạm ràng buộc UNIQUE).' },
  23503: { statusCode: 409, code: 'INVALID_REFERENCE', message: 'Tham chiếu không hợp lệ (vi phạm khóa ngoại).' },
  23514: { statusCode: 400, code: 'CONSTRAINT_VIOLATION', message: 'Dữ liệu vi phạm ràng buộc toàn vẹn.' },
  '22P02': { statusCode: 400, code: 'INVALID_INPUT_SYNTAX', message: 'Dữ liệu sai định dạng.' },
  40001: { statusCode: 409, code: 'CONFLICT_RETRY', message: 'Xung đột giao dịch, vui lòng thử lại.' },
};

// eslint-disable-next-line no-unused-vars
export function errorHandler(error, req, res, _next) {
  if (error instanceof AppError) {
    const body = { code: error.code, message: error.message };
    if (error.details !== undefined) body.details = error.details;
    res.status(error.statusCode).json(body);
    return;
  }

  // Lỗi do body-parser khi client gửi JSON hỏng / payload quá lớn.
  if (error?.type === 'entity.parse.failed') {
    res.status(400).json({ code: 'INVALID_JSON', message: 'Body không phải JSON hợp lệ.' });
    return;
  }

  if (error?.type === 'entity.too.large') {
    res.status(413).json({ code: 'PAYLOAD_TOO_LARGE', message: 'Body vượt quá giới hạn cho phép.' });
    return;
  }

  const mapped = PG_ERROR_MAP[error?.code];
  if (mapped) {
    res.status(mapped.statusCode).json({ code: mapped.code, message: mapped.message });
    return;
  }

  console.error(`[sales-service] Unhandled error on ${req.method} ${req.originalUrl}:`, error);
  res.status(500).json({ code: 'INTERNAL_ERROR', message: 'Internal server error' });
}
