import { Router } from 'express';
import healthRoutes from './health.routes.js';
import saleRoutes from './sale.routes.js';
import payosRoutes from './payos.routes.js';

const router = Router();

router.use('/health', healthRoutes);
router.use('/api/sales', saleRoutes);
router.use('/api/payments/payos', payosRoutes);

export default router;
