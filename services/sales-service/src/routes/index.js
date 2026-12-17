import { Router } from 'express';
import healthRoutes from './health.routes.js';
import saleRoutes from './sale.routes.js';
import payosRoutes from './payos.routes.js';

const router = Router();

router.use('/health', healthRoutes);
// Public: webhook PayOS + trang return/cancel (không yêu cầu đăng nhập).
router.use(payosRoutes);
router.use('/api/sale/sales', saleRoutes);
// Alias giữ tương thích ngược cho các script/client cũ gọi trực tiếp.
router.use('/api/sales', saleRoutes);

export default router;
