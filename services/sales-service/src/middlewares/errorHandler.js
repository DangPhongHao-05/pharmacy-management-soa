// eslint-disable-next-line no-unused-vars
export function errorHandler(error, _req, res, _next) {
  console.error('[sales-service] Unhandled error:', error);
  res.status(500).json({ message: 'Internal server error' });
}
