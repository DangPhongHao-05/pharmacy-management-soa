# AGENTS.md — services/sales-service

Read the root `AGENTS.md` first for shared rules. This file only covers work inside `services/sales-service/`.

## Local scope

- All implementation, tests, migrations, and local environment changes for this service belong in this folder.
- Do not fix an issue in another service, the frontend, `database/`, or shared docs. If the blocker is outside this folder, keep the local workaround here and write a report under `docs/report/` using the root template.
- Local references: `README.md`, `docs/payment-feature-plan.md`, `db/README.md`. Root `docs/srs.md` and `docs/db-schema.md` are reference material only; do not edit them from this service.

## Service shape

- Express 4, ESM (`"type": "module"`), Node >= 20. Entrypoint: `src/server.js` -> `src/app.js` -> `src/routes/index.js`.
- Exposed routes: `GET /health` (public), `/api/sales` + `/api/sales/:saleId/payments[/payos...]` (business routes require identity), and public PayOS endpoints `POST /api/webhooks/payos`, `GET /api/payos/return`, `GET /api/payos/cancel` (signature/return pages, no `requireUser`).
- Layers: `routes -> controllers -> services -> models`. Models accept an optional `pg` client so they can run inside `withTransaction()`; keep that contract.
- Tables owned here: `sales`, `sale_details`, `payments`, `invoices`, `payment_intents` (PayOS intents). Migrations: `db/migrations/001_payment.sql`, `db/migrations/002_payos.sql` (manual, idempotent).

## Commands

```powershell
cd services/sales-service
npm install
Copy-Item .env.example .env   # then set SOA_PHARMACY_MANAGEMENT_SALES_SUPABASE_URL
npm run dev                   # node --watch src/server.js
npm start                     # production entrypoint
npm test                      # toàn bộ unit test (node --test, tự tìm *.test.js)

node --test tests/money.test.js        # focused test
node --test tests/validators.test.js
node --test tests/invoiceNumber.test.js
node --test tests/serializers.test.js
node scripts/smoke-api.mjs             # service must already be running
$env:BASE_URL="http://localhost:3999"; node scripts/smoke-api.mjs
```

- `npm test` runs `node --test` (auto-discovers `*.test.js`); no database is required.
- `tests/coreClient.test.js` starts an in-process gRPC server from `src/protos/inventory.proto` and points `CORE_GRPC_URL` at it before importing the client, so it covers the real gRPC path (success, idempotent marker, stock rejection, retry) without Core running. Do not replace it with a `fetch` stub — deduction no longer uses REST.
- No lint or typecheck script exists; tests use `node:test`. Unit tests do not need a database.
- DB paths are not covered by automated tests. Use `/health` (503 when the DB is down) and the smoke script; the script skips DB-dependent scenarios when health reports `db: "down"`.

## Local configuration

- `src/config/env.js` loads `services/sales-service/.env` by absolute path (not by the current working directory) and throws if `SOA_PHARMACY_MANAGEMENT_SALES_SUPABASE_URL` is missing.
- `.env.example` now matches Core's Kestrel config: REST `http://localhost:5000`, gRPC `localhost:5001`, and it includes `SOA_PHARMACY_MANAGEMENT_SALES_JWT_SIGNER_KEY`. Verify the actual running Core endpoints before changing them.
- `SOA_PHARMACY_MANAGEMENT_SALES_CORE_SERVICE_RETRIES` must be >= 1; `0` falls back to the default of 2 (`toPositiveInt`).
- `PAYOS_*` variables in `.env.example` are not consumed by any code yet. If you implement PayOS, load the `payos-nodejs` skill first.
- Default HTTP port: 3000 (`SOA_PHARMACY_MANAGEMENT_SALES_PORT`).
- PayOS env: `PAYOS_CLIENT_ID/API_KEY/CHECKSUM_KEY` (optional; missing → PayOS endpoints return 503 `PAYOS_NOT_CONFIGURED`), `SOA_PHARMACY_MANAGEMENT_SALES_PUBLIC_URL` (defaults to `http://localhost:<port>`), optional `PAYOS_RETURN_URL`/`PAYOS_CANCEL_URL`, `PAYOS_LINK_TTL_SECONDS` (900), `PAYOS_MIN_AMOUNT` (1000), `PAYOS_TIMEOUT_MS` (10000).
- `orderCode` sent to PayOS is `payment_intents.intent_id` — do not add a separate order-code column.

## Payment flow and invariants

- API money is VND (decimal, max 2 places). Internal calculations use integer **cents**; DB columns are `NUMERIC(12,2)` written as strings. Use `src/utils/money.js` instead of raw arithmetic.
- `POST /api/sales` creates a `PENDING` sale, validates items, snapshots price/unit data, and optionally pre-checks batches/expiry through the Core REST client. It does **not** deduct stock.
- The last payment settles the sale: `settleSaleInTransaction()` calls the Core gRPC `InventoryGrpc/DeductStockForSale` with `quantityBase` **inside** the DB transaction, then sets `COMPLETED`/`PAID` and issues the invoice. Do not move deduction outside the transaction.
- A zero-total sale (100% discount) settles immediately during creation and still calls Core to deduct stock.
- The local proto is `src/protos/inventory.proto`. Treat it as a contract copy, not a place to invent changes; if the contract itself must change, report it instead of editing the other service.
- The local gRPC client treats the Vietnamese message `đã được xuất kho trước đó` as idempotent success. This is a brittle string match in `src/clients/coreService.client.js`; if the external message changes, report it and adjust the local handling.
- Auth accepts HS512 JWTs signed with `SOA_PHARMACY_MANAGEMENT_SALES_JWT_SIGNER_KEY`. If the key is empty, it trusts `x-user-id` (development only). There is no role-based authorization yet.
- Cancellation is allowed only before any payment is recorded; there is no refund flow.
- Invoice number format is `INV-YYYYMMDD-<saleId>` in Asia/Saigon. `invoices.sale_id` is UNIQUE, so a sale has at most one invoice.
- Idempotent payment replay returns HTTP 200; a new payment returns 201. Error responses are `{ code, message, details? }` with stable codes such as `VALIDATION_ERROR`, `UNAUTHORIZED`, `NOT_FOUND`, `INVALID_STATE`, `PAYMENT_EXCEEDS_DUE`, `STOCK_REJECTED`, `INVOICE_NOT_ISSUED`, `IDEMPOTENCY_KEY_CONFLICT`, `PAYMENT_INTENT_PENDING`, `INVALID_WEBHOOK_SIGNATURE`, `PAYOS_NOT_CONFIGURED`, `PAYOS_UNAVAILABLE`, `UPSTREAM_UNAVAILABLE`.
- `GET /api/sales/:id/invoice` returns 409 `INVOICE_NOT_ISSUED` until the sale is fully paid; it is not a 404.

## PayOS online payment invariants

- Link creation is allowed only for `PENDING` sales and charges the **full remaining due** (`total − Σ PAID`); amount must be an integer VND value ≥ `PAYOS_MIN_AMOUNT`.
- An intent row is committed **before** calling PayOS, so a lost link response never loses the `orderCode`. At most one `PENDING` intent per sale (partial unique index).
- Only the signed webhook is authoritative. `returnUrl`/`cancelUrl` pages never mark a sale paid.
- Webhook settlement reuses `settleSaleInTransaction()` (gRPC stock deduction + invoice) inside one DB transaction; the `payments` row uses method `PAYOS`, `transaction_reference = PayOS reference`, `idempotency_key = payos:<intentId>`.
- Money received but not settleable (stock rejected, sale cancelled/completed, amount changed) ⇒ intent `PAID_UNSETTLED`, HTTP 200 to stop PayOS retries, manual refund required. Transient Core/DB errors ⇒ 5xx so PayOS retries.
- D4: recording any non-PayOS payment, or cancelling a sale, triggers a best-effort cancel of the active PayOS link (`cancelActivePayosIntentForSale`). It never blocks the response.
- `PAYOS` must not be accepted by the manual `POST /payments` endpoint; it is written only by the webhook.
- `GET /api/sales/:id/payments` and the invoice view include `PAYOS` payments like any other method.
- `Idempotency-Key` is unique per payment, but the service also verifies it belongs to the requested sale (`assertIdempotencyKeyOwnership`); reusing a key on another sale returns 409 `IDEMPOTENCY_KEY_CONFLICT` instead of leaking that sale's payment.
- `GET /api/sales?fromDate=YYYY-MM-DD&toDate=YYYY-MM-DD` treats date-only values as Vietnam business days (00:00 → 23:59:59.999, UTC+7).

## Database and local docs

- There is no migration runner. Apply `db/migrations/001_payment.sql` then `db/migrations/002_payos.sql` manually in the Supabase SQL editor. They ALTER existing tables, so the base tables must exist first.
- `docs/payment-feature-plan.md` records the local design decisions and traceability. Root `docs/report/*` records integration assumptions; read them when touching payment behavior, but do not edit them.
- If local behavior must diverge because an external contract/doc is wrong, keep the divergence local and document it in a new report.

## Code conventions

- ESM imports use explicit `.js` extensions. No TypeScript.
- Use JSDoc on exported functions and keep comments/messages in the existing Vietnamese style where practical.
- Controllers validate and serialize; services own transactions/business rules; models own SQL. Keep money conversion in the money utils.
- Status/method values live in `src/constants/`; add new values there and keep DB CHECK constraints in sync.
- Prefer built-in `fetch` and `node:crypto`; avoid adding dependencies unless the task truly requires them.
