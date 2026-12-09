/**
 * Sinh số hóa đơn — docs/srs.md §6.1 bảng Invoices (InvoiceNumber, UNIQUE).
 *
 * Định dạng: INV-YYYYMMDD-<saleId>, ví dụ INV-20261209-101.
 * Ngày lấy theo múi giờ Việt Nam (Asia/Saigon) để khớp ngày nghiệp vụ của nhà thuốc.
 * Tính duy nhất: `invoices.sale_id` là UNIQUE nên mỗi phiếu chỉ có một số hóa đơn.
 */

const SAIGON_TIME_ZONE = 'Asia/Saigon';

/**
 * @param {number} saleId
 * @param {Date} [issuedAt]
 * @returns {string}
 */
export function buildInvoiceNumber(saleId, issuedAt = new Date()) {
  const formatted = new Intl.DateTimeFormat('en-CA', {
    timeZone: SAIGON_TIME_ZONE,
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).format(issuedAt);

  const compactDate = formatted.replaceAll('-', '');
  return `INV-${compactDate}-${saleId}`;
}
