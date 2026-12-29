import { Router } from 'express';
import { asyncHandler } from '../utils/asyncHandler.js';
import { requireUser, requireRole } from '../middlewares/auth.js';
import * as saleController from '../controllers/sale.controller.js';
import paymentRoutes from './payment.routes.js';

const router = Router();

// Mọi API nghiệp vụ đều yêu cầu danh tính và vai trò hợp lệ (docs/simple-srs.md §2.5).
router.post('/', requireUser, requireRole('MANAGER', 'STAFF'), asyncHandler(saleController.createSale));
router.get('/', requireUser, requireRole('MANAGER', 'STAFF'), asyncHandler(saleController.listSales));
router.get('/:saleId', requireUser, requireRole('MANAGER', 'STAFF'), asyncHandler(saleController.getSale));
router.post('/:saleId/cancel', requireUser, requireRole('MANAGER', 'STAFF'), asyncHandler(saleController.cancelSale));
router.post('/:saleId/refund', requireUser, requireRole('MANAGER'), asyncHandler(saleController.refundSale));
router.get('/:saleId/invoice', requireUser, requireRole('MANAGER', 'STAFF'), asyncHandler(saleController.getInvoice));

router.use('/:saleId/payments', requireUser, requireRole('MANAGER', 'STAFF'), paymentRoutes);

export default router;
