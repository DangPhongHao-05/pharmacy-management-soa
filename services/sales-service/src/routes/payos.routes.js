import { Router } from 'express';
import { asyncHandler } from '../utils/asyncHandler.js';
import { requireUser } from '../middlewares/auth.js';
import * as payosController from '../controllers/payos.controller.js';

/** Router public & quản trị cho callback/webhook payOS: mount tại /api/payments/payos */
const router = Router();

router.post('/webhook', asyncHandler(payosController.receiveWebhook));
router.post('/confirm-webhook', requireUser, asyncHandler(payosController.confirmWebhook));
router.get('/return', payosController.handleReturn);
router.get('/cancel', payosController.handleCancel);

export default router;
