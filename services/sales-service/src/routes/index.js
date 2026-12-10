import { Router } from 'express';
import healthRoutes from './health.routes.js';
import saleRoutes from './sale.routes.js';

const router = Router();

router.use('/health', healthRoutes);
router.use('/api/sales', saleRoutes);

export default router;
