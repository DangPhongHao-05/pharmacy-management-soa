import { Router } from 'express';
import { asyncHandler } from '../utils/asyncHandler.js';
import * as paymentController from '../controllers/payment.controller.js';

/** Router con: mount tại /api/sales/:saleId/payments */
const router = Router({ mergeParams: true });

// PayOS: tạo/trả lại link, tra cứu trạng thái, huỷ link.
router.post('/payos', asyncHandler(paymentController.createPayosPayment));
router.get('/payos/:intentId', asyncHandler(paymentController.getPayosPayment));
router.post('/payos/:intentId/cancel', asyncHandler(paymentController.cancelPayosPayment));

router.post('/', asyncHandler(paymentController.createPayment));
router.get('/', asyncHandler(paymentController.listPayments));

export default router;
