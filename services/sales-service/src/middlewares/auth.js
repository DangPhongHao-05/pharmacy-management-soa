import crypto from 'node:crypto';
import { env } from '../config/env.js';
import { ForbiddenError, UnauthorizedError } from '../errors/AppError.js';

/**
 * Xác thực người dùng cho các API nghiệp vụ.
 *
 * auth-service (Java) ký access token bằng HS512 với khoá `jwt.signer-key`;
 * `sub` là userId. Service này xác minh chữ ký bằng node:crypto để tránh thêm dependency.
 *
 * Khi chưa cấu hình JWT_SIGNER_KEY (môi trường dev), middleware chấp nhận header
 * `x-user-id` (và `x-user-role` do Gateway gắn xuống).
 */

let warnedAboutFallback = false;

/**
 * Chuẩn hoá tên role (ví dụ: "ROLE_MANAGER" → "MANAGER").
 * @param {unknown} raw
 * @returns {string | null}
 */
export function normalizeRole(raw) {
  if (raw === undefined || raw === null) return null;
  const text = String(raw).trim().toUpperCase();
  if (!text) return null;
  return text.startsWith('ROLE_') ? text.slice(5) : text;
}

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

  return {
    id: userId,
    username: claims.username ?? null,
    role: normalizeRole(claims.role ?? claims.scope ?? null),
  };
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
      const tokenUser = verifyAccessToken(token);
      req.user = {
        ...tokenUser,
        username:
          tokenUser.username ??
          req.get('x-username') ??
          req.get('x-user-username') ??
          null,
        role: tokenUser.role ?? normalizeRole(req.get('x-user-role')),
      };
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

    const roleHeader = normalizeRole(req.get('x-user-role'));
    req.user = {
      id: userId,
      username: req.get('x-username') ?? req.get('x-user-username') ?? null,
      // Trong dev nếu không truyền x-user-role thì mặc định MANAGER để script smoke cũ không gãy.
      role: roleHeader ?? 'MANAGER',
    };
    return next();
  } catch (error) {
    return next(error);
  }
}

/**
 * Kiểm tra vai trò người dùng (phải đặt sau `requireUser`).
 * @param {...string} allowedRoles
 * @returns {import('express').RequestHandler}
 */
export function requireRole(...allowedRoles) {
  const allowed = new Set(allowedRoles.map((r) => normalizeRole(r)).filter(Boolean));

  return (req, _res, next) => {
    const userRole = normalizeRole(req.user?.role);
    if (!userRole || !allowed.has(userRole)) {
      return next(
        new ForbiddenError('Bạn không có quyền thực hiện thao tác này.', {
          requiredRoles: Array.from(allowed),
        }),
      );
    }
    return next();
  };
}
