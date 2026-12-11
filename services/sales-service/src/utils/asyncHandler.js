/**
 * Express 4 không tự bắt lỗi của async handler, nên mọi controller async
 * phải được bọc qua hàm này để lỗi rơi vào errorHandler.
 * @param {(req: import('express').Request, res: import('express').Response, next: import('express').NextFunction) => Promise<unknown>} handler
 */
export function asyncHandler(handler) {
  return function wrapped(req, res, next) {
    Promise.resolve(handler(req, res, next)).catch(next);
  };
}
