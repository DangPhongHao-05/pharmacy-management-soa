import { createApp } from './app.js';
import { env } from './config/env.js';
import { closePool } from './config/db.js';
import { closeCoreClient } from './clients/coreService.client.js';

const app = createApp();

const server = app.listen(env.port, () => {
  console.log(`[sales-service] Listening on http://localhost:${env.port} (${env.nodeEnv})`);
});

let isShuttingDown = false;

async function shutdown(signal) {
  if (isShuttingDown) return;
  isShuttingDown = true;

  console.log(`[sales-service] ${signal} received, shutting down...`);

  const forceExit = setTimeout(() => {
    console.error('[sales-service] Graceful shutdown timed out, forcing exit.');
    process.exit(1);
  }, 10_000);
  forceExit.unref();

  server.close(async () => {
    try {
      await closePool();
      closeCoreClient();
      console.log('[sales-service] Database pool and Core gRPC channel closed. Bye!');
      process.exit(0);
    } catch (error) {
      console.error('[sales-service] Error while closing database pool:', error);
      process.exit(1);
    }
  });
}

process.on('SIGINT', () => shutdown('SIGINT'));
process.on('SIGTERM', () => shutdown('SIGTERM'));
