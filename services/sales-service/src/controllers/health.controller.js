import { checkConnection } from '../config/db.js';

/**
 * GET /health
 * Liveness probe + database readiness check.
 */
export async function getHealth(_req, res) {
  try {
    await checkConnection();
    res.status(200).json({
      status: 'ok',
      service: 'sales-service',
      db: 'up',
      timestamp: new Date().toISOString(),
    });
  } catch (error) {
    res.status(503).json({
      status: 'error',
      service: 'sales-service',
      db: 'down',
      message: error.message,
      timestamp: new Date().toISOString(),
    });
  }
}
