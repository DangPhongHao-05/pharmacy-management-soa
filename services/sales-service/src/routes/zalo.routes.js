import { Router } from 'express';
import { asyncHandler } from '../utils/asyncHandler.js';
import { requireUser, requireRole } from '../middlewares/auth.js';
import * as zaloWebhookController from '../controllers/zaloWebhook.controller.js';

/**
 * Route Zalo Bot:
 * - Webhook công khai (xác thực qua X-Bot-Api-Secret-Token), không mount sau requireUser.
 * - Quản lý webhook yêu cầu MANAGER.
 */
const router = Router();

router.post('/api/sale/webhooks/zalo', asyncHandler(zaloWebhookController.zaloWebhook));
// Alias giữ tương thích ngược
router.post('/api/webhooks/zalo', asyncHandler(zaloWebhookController.zaloWebhook));

router.get(
  '/api/sale/zalo/webhook',
  requireUser,
  requireRole('MANAGER'),
  asyncHandler(zaloWebhookController.getWebhookStatus),
);
router.post(
  '/api/sale/zalo/webhook/register',
  requireUser,
  requireRole('MANAGER'),
  asyncHandler(zaloWebhookController.registerWebhook),
);
router.delete(
  '/api/sale/zalo/webhook',
  requireUser,
  requireRole('MANAGER'),
  asyncHandler(zaloWebhookController.deleteWebhook),
);

// Alias giữ tương thích ngược
router.get(
  '/api/zalo/webhook',
  requireUser,
  requireRole('MANAGER'),
  asyncHandler(zaloWebhookController.getWebhookStatus),
);
router.post(
  '/api/zalo/webhook/register',
  requireUser,
  requireRole('MANAGER'),
  asyncHandler(zaloWebhookController.registerWebhook),
);
router.delete(
  '/api/zalo/webhook',
  requireUser,
  requireRole('MANAGER'),
  asyncHandler(zaloWebhookController.deleteWebhook),
);

export default router;
