/**
 * Lỗi nghiệp vụ có mã HTTP + mã lỗi ổn định cho client.
 * `errorHandler` sẽ map AppError thành response JSON thống nhất.
 */
export class AppError extends Error {
  /**
   * @param {string} message
   * @param {{ statusCode?: number, code?: string, details?: object, cause?: Error }} [options]
   */
  constructor(message, { statusCode = 500, code = 'INTERNAL_ERROR', details, cause } = {}) {
    super(message, cause ? { cause } : undefined);
    this.name = new.target.name;
    this.statusCode = statusCode;
    this.code = code;
    this.details = details;
  }
}

/** 400 — dữ liệu đầu vào không hợp lệ. */
export class ValidationError extends AppError {
  constructor(message, details) {
    super(message, { statusCode: 400, code: 'VALIDATION_ERROR', details });
  }
}

/** 404 — không tìm thấy tài nguyên. */
export class NotFoundError extends AppError {
  constructor(message, details) {
    super(message, { statusCode: 404, code: 'NOT_FOUND', details });
  }
}

/** 409 — trạng thái nghiệp vụ không cho phép thao tác. */
export class ConflictError extends AppError {
  constructor(message, { code = 'INVALID_STATE', details } = {}) {
    super(message, { statusCode: 409, code, details });
  }
}

/** 401 — thiếu hoặc sai danh tính người dùng. */
export class UnauthorizedError extends AppError {
  constructor(message, details) {
    super(message, { statusCode: 401, code: 'UNAUTHORIZED', details });
  }
}

/** 403 — không đủ quyền thực hiện thao tác. */
export class ForbiddenError extends AppError {
  constructor(message, details) {
    super(message, { statusCode: 403, code: 'FORBIDDEN', details });
  }
}

/** 502 — Core Service lỗi hoặc không phản hồi. */
export class UpstreamError extends AppError {
  constructor(message, { code = 'UPSTREAM_UNAVAILABLE', details } = {}) {
    super(message, { statusCode: 502, code, details });
  }
}
