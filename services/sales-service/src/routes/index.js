import { Router } from 'express';
import healthRoutes from './health.routes.js';

const router = Router();

router.use('/health', healthRoutes);

// Business routes (sales, sale details, ...) will be added here later.

export default router;
