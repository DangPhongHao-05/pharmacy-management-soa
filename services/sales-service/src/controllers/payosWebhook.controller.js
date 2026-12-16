import { handlePayosWebhook } from '../services/payosWebhook.service.js';

/**
 * POST /api/webhooks/payos — PayOS gọi server-to-server.
 * Không yêu cầu đăng nhập: bảo vệ bằng chữ ký webhook.
 */
export async function payosWebhook(req, res) {
  const result = await handlePayosWebhook(req.body);
  res.status(200).json({ success: true, status: result.status });
}

function renderPage(title, message) {
  return `<!doctype html>
<html lang="vi">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>${title}</title>
  <style>
    body { font-family: system-ui, sans-serif; margin: 0; min-height: 100vh;
           display: flex; align-items: center; justify-content: center; background: #f5f6f8; }
    main { max-width: 420px; padding: 32px; background: #fff; border-radius: 12px;
           box-shadow: 0 8px 24px rgba(0,0,0,.08); text-align: center; }
    h1 { font-size: 20px; margin: 0 0 12px; }
    p { margin: 0; color: #555; line-height: 1.5; }
  </style>
</head>
<body>
  <main>
    <h1>${title}</h1>
    <p>${message}</p>
  </main>
</body>
</html>`;
}

/**
 * GET /api/payos/return — trang PayOS chuyển khách về sau khi thanh toán.
 * Không xác nhận thanh toán ở đây; trạng thái thật lấy từ webhook/DB.
 */
export function payosReturnPage(req, res) {
  const raw = Number.parseInt(String(req.query.orderCode ?? ''), 10);
  const orderCode = Number.isSafeInteger(raw) && raw > 0 ? raw : null;
  const message = orderCode
    ? `Đã nhận mã đơn ${orderCode}. Hệ thống đang xác nhận thanh toán, vui lòng quay lại ứng dụng bán hàng.`
    : 'Hệ thống đang xác nhận thanh toán, vui lòng quay lại ứng dụng bán hàng.';

  res.status(200).type('html').send(renderPage('Thanh toán PayOS', message));
}

/**
 * GET /api/payos/cancel — trang khi khách huỷ thanh toán trên PayOS.
 */
export function payosCancelPage(_req, res) {
  res
    .status(200)
    .type('html')
    .send(renderPage('Đã huỷ thanh toán', 'Giao dịch chưa được thanh toán. Vui lòng quay lại ứng dụng bán hàng.'));
}
