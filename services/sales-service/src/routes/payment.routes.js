import { Router } from 'express';
import { asyncHandler } from '../utils/asyncHandler.js';
import * as paymentController from '../controllers/payment.controller.js';
import * as payosController from '../controllers/payos.controller.js';

/** Router con: mount tại /api/sales/:saleId/payments */
const router = Router({ mergeParams: true });

router.post('/', asyncHandler(paymentController.createPayment));
router.get('/', asyncHandler(paymentController.listPayments));

router.post('/payos', asyncHandler(payosController.createPayosLink));
router.get('/payos/:orderCode', asyncHandler(payosController.getPayosStatus));
router.post('/payos/:orderCode/cancel', asyncHandler(payosController.cancelPayosLink));

export default router;
