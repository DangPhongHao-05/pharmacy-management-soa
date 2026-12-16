import { Router } from 'express';
import { asyncHandler } from '../utils/asyncHandler.js';
import * as payosWebhookController from '../controllers/payosWebhook.controller.js';

/**
 * Route công khai cho PayOS: webhook (server-to-server) và trang return/cancel.
 * Không mount sau requireUser.
 */
const router = Router();

router.post('/api/webhooks/payos', asyncHandler(payosWebhookController.payosWebhook));
router.get('/api/payos/return', payosWebhookController.payosReturnPage);
router.get('/api/payos/cancel', payosWebhookController.payosCancelPage);

export default router;
