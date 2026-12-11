import crypto from 'node:crypto';
import { env } from '../config/env.js';
import { UnauthorizedError } from '../errors/AppError.js';

/**
 * Xác thực người dùng cho các API nghiệp vụ.
 *
 * auth-service (Java) ký access token bằng HS512 với khoá `jwt.signer-key`;
 * `sub` là userId. Service này xác minh chữ ký bằng node:crypto để tránh thêm dependency.
 *
 * Khi chưa cấu hình JWT_SIGNER_KEY (môi trường dev), middleware chấp nhận header
 * `x-user-id`. Xem docs/report/ để biết lý do và phạm vi áp dụng.
 */

let warnedAboutFallback = false;

function verifyAccessToken(token) {
  const parts = token.split('.');
  if (parts.length !== 3) {
    throw new UnauthorizedError('Access token không đúng định dạng JWT.');
  }

  const [header, payload, signature] = parts;
  const expected = crypto
    .createHmac('sha512', env.jwtSignerKey)
    .update(`${header}.${payload}`)
    .digest('base64url');

  const expectedBuffer = Buffer.from(expected);
  const actualBuffer = Buffer.from(signature);

  if (
    expectedBuffer.length !== actualBuffer.length ||
    !crypto.timingSafeEqual(expectedBuffer, actualBuffer)
  ) {
    throw new UnauthorizedError('Chữ ký access token không hợp lệ.');
  }

  let claims;
  try {
    claims = JSON.parse(Buffer.from(payload, 'base64url').toString('utf8'));
  } catch {
    throw new UnauthorizedError('Payload access token không hợp lệ.');
  }

  if (claims.type && claims.type !== 'access') {
    throw new UnauthorizedError('Token không phải access token.');
  }

  if (claims.exp && claims.exp * 1000 <= Date.now()) {
    throw new UnauthorizedError('Access token đã hết hạn.');
  }

  const userId = Number(claims.sub);
  if (!Number.isSafeInteger(userId) || userId <= 0) {
    throw new UnauthorizedError('Access token thiếu userId hợp lệ (claim "sub").');
  }

  return { id: userId, username: claims.username ?? null };
}

/**
 * @type {import('express').RequestHandler}
 */
export function requireUser(req, _res, next) {
  try {
    const authorization = req.get('authorization') ?? '';
    const [scheme, token] = authorization.split(' ');

    if (env.jwtSignerKey) {
      if (scheme?.toLowerCase() !== 'bearer' || !token) {
        throw new UnauthorizedError('Thiếu access token (Authorization: Bearer ...).');
      }
      req.user = verifyAccessToken(token);
      return next();
    }

    const rawUserId = req.get('x-user-id');
    if (!rawUserId) {
      throw new UnauthorizedError(
        'Thiếu danh tính: gửi "Authorization: Bearer <token>" hoặc "x-user-id" (chỉ dev).',
      );
    }

    const userId = Number(rawUserId);
    if (!Number.isSafeInteger(userId) || userId <= 0) {
      throw new UnauthorizedError('Header "x-user-id" không hợp lệ.');
    }

    if (!warnedAboutFallback) {
      warnedAboutFallback = true;
      console.warn(
        '[sales-service] JWT_SIGNER_KEY chưa cấu hình — đang tin header "x-user-id" (chỉ dùng khi dev).',
      );
    }

    req.user = { id: userId, username: null };
    return next();
  } catch (error) {
    return next(error);
  }
}
