ALTER TABLE medicine_batches
  ADD COLUMN IF NOT EXISTS unit_cost NUMERIC(12, 2) NOT NULL DEFAULT 0;

UPDATE medicine_batches mb
SET unit_cost = latest.import_price
FROM (
  SELECT DISTINCT ON (id.medicine_id, id.batch_number)
    id.medicine_id,
    id.batch_number,
    id.import_price
  FROM import_details id
  JOIN import_receipts ir ON ir.id = id.import_id
  WHERE ir.status = 'CONFIRMED' AND id.import_price > 0
  ORDER BY id.medicine_id, id.batch_number, ir.created_at DESC, id.id DESC
) latest
WHERE mb.medicine_id = latest.medicine_id
  AND mb.batch_number = latest.batch_number
  AND mb.unit_cost = 0;
