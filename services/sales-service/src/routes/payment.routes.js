import { Router } from 'express';
import { asyncHandler } from '../utils/asyncHandler.js';
import * as paymentController from '../controllers/payment.controller.js';

/** Router con: mount tại /api/sales/:saleId/payments */
const router = Router({ mergeParams: true });

router.post('/', asyncHandler(paymentController.createPayment));
router.get('/', asyncHandler(paymentController.listPayments));

export default router;
