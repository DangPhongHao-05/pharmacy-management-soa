import { Router } from 'express';
import healthRoutes from './health.routes.js';
import saleRoutes from './sale.routes.js';
import payosRoutes from './payos.routes.js';
import customerRoutes from './customer.routes.js';
import zaloRoutes from './zalo.routes.js';

const router = Router();

router.use('/health', healthRoutes);
// Public: webhook PayOS + Zalo Bot + trang return/cancel (không yêu cầu đăng nhập).
router.use(payosRoutes);
router.use(zaloRoutes);
router.use('/api/sale/sales', saleRoutes);
router.use('/api/sale/customers', customerRoutes);
// Alias giữ tương thích ngược cho các script/client cũ gọi trực tiếp.
router.use('/api/sales', saleRoutes);
router.use('/api/customers', customerRoutes);

export default router;
