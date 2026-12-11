import { Router } from 'express';
import { asyncHandler } from '../utils/asyncHandler.js';
import { requireUser } from '../middlewares/auth.js';
import * as saleController from '../controllers/sale.controller.js';
import paymentRoutes from './payment.routes.js';

const router = Router();

// Mọi API nghiệp vụ đều yêu cầu danh tính người dùng (docs/simple-srs.md §2.5).
router.post('/', requireUser, asyncHandler(saleController.createSale));
router.get('/', requireUser, asyncHandler(saleController.listSales));
router.get('/:saleId', requireUser, asyncHandler(saleController.getSale));
router.post('/:saleId/cancel', requireUser, asyncHandler(saleController.cancelSale));
router.get('/:saleId/invoice', requireUser, asyncHandler(saleController.getInvoice));

router.use('/:saleId/payments', requireUser, paymentRoutes);

export default router;
