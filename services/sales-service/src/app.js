import express from 'express';
import cors from 'cors';
import routes from './routes/index.js';
import { notFound } from './middlewares/notFound.js';
import { errorHandler } from './middlewares/errorHandler.js';

export function createApp() {
  const app = express();

  app.disable('x-powered-by');
  app.use(cors());
  app.use(express.json());

  app.use('/', routes);

  app.use(notFound);
  app.use(errorHandler);

  return app;
}
