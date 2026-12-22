import { Router } from 'express';
import { asyncHandler } from '../utils/asyncHandler.js';
import * as zaloWebhookController from '../controllers/zaloWebhook.controller.js';

/**
 * Route công khai cho Zalo Bot webhook (xác thực qua X-Bot-Api-Secret-Token).
 * Không mount sau requireUser.
 */
const router = Router();

router.post('/api/sale/webhooks/zalo', asyncHandler(zaloWebhookController.zaloWebhook));
// Alias giữ tương thích ngược
router.post('/api/webhooks/zalo', asyncHandler(zaloWebhookController.zaloWebhook));

export default router;
