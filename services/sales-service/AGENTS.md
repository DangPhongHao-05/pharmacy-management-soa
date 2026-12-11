# AGENTS.md — services/sales-service

Read the root `AGENTS.md` first for shared rules. This file only covers work inside `services/sales-service/`.

## Local scope

- All implementation, tests, migrations, and local environment changes for this service belong in this folder.
- Do not fix an issue in another service, the frontend, `database/`, or shared docs. If the blocker is outside this folder, keep the local workaround here and write a report under `docs/report/` using the root template.
- Local references: `README.md`, `docs/payment-feature-plan.md`, `db/README.md`. Root `docs/srs.md` and `docs/db-schema.md` are reference material only; do not edit them from this service.

## Service shape

- Express 4, ESM (`"type": "module"`), Node >= 20. Entrypoint: `src/server.js` -> `src/app.js` -> `src/routes/index.js`.
- Exposed routes: `GET /health` (public), and `/api/sales` + `/api/sales/:saleId/payments` (all business routes require identity). Payment routes inherit `requireUser` from the sale router.
- Layers: `routes -> controllers -> services -> models`. Models accept an optional `pg` client so they can run inside `withTransaction()`; keep that contract.
- Tables owned here: `sales`, `sale_details`, `payments`, `invoices`. Migration: `db/migrations/001_payment.sql` (manual, idempotent).

## Commands

```powershell
cd services/sales-service
npm install
Copy-Item .env.example .env   # then set SOA_PHARMACY_MANAGEMENT_SALES_SUPABASE_URL
npm run dev                   # node --watch src/server.js
npm start                     # production entrypoint

node --test tests/money.test.js        # focused test
node --test tests/validators.test.js
node --test tests/invoiceNumber.test.js
node --test tests/serializers.test.js
node scripts/smoke-api.mjs             # service must already be running
$env:BASE_URL="http://localhost:3999"; node scripts/smoke-api.mjs
```

- `npm test` is currently broken on this machine (Node 22): `node --test tests/` is resolved as a module path instead of a directory. Run explicit test files.
- `tests/coreClient.test.js` is stale: it stubs `fetch`, but `src/clients/coreService.client.js` now deducts stock through gRPC. It also fails if `@grpc/*` is not installed. Do not treat this file as a passing regression gate until it is rewritten.
- No lint or typecheck script exists; tests use `node:test`. Unit tests do not need a database.
- DB paths are not covered by automated tests. Use `/health` (503 when the DB is down) and the smoke script; the script skips DB-dependent scenarios when health reports `db: "down"`.

## Local configuration

- `src/config/env.js` loads `services/sales-service/.env` by absolute path (not by the current working directory) and throws if `SOA_PHARMACY_MANAGEMENT_SALES_SUPABASE_URL` is missing.
- `.env.example` still points the Core REST URL at `http://localhost:5077`, while the code fallback is `http://localhost:5000`. Treat the example as stale: verify the actual running Core address and set the correct value in your local `.env`.
- `.env.example` currently omits `SOA_PHARMACY_MANAGEMENT_SALES_JWT_SIGNER_KEY` even though `env.js` still reads it. Add it locally if you need JWT verification; otherwise the dev fallback trusts `x-user-id`.
- `PAYOS_*` variables in `.env.example` are not consumed by any code yet. If you implement PayOS, load the `payos-nodejs` skill first.
- Default HTTP port: 3000 (`SOA_PHARMACY_MANAGEMENT_SALES_PORT`).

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
- Idempotent payment replay returns HTTP 200; a new payment returns 201. Error responses are `{ code, message, details? }` with stable codes such as `VALIDATION_ERROR`, `UNAUTHORIZED`, `NOT_FOUND`, `INVALID_STATE`, `PAYMENT_EXCEEDS_DUE`, `STOCK_REJECTED`, `INVOICE_NOT_ISSUED`, `UPSTREAM_UNAVAILABLE`.
- `GET /api/sales/:id/invoice` returns 409 `INVOICE_NOT_ISSUED` until the sale is fully paid; it is not a 404.

## Database and local docs

- There is no migration runner. Apply `db/migrations/001_payment.sql` manually in the Supabase SQL editor. It ALTERs existing `sales` and `sale_details`, so those base tables must exist first.
- `docs/payment-feature-plan.md` records the local design decisions and traceability. Root `docs/report/*` records integration assumptions; read them when touching payment behavior, but do not edit them.
- If local behavior must diverge because an external contract/doc is wrong, keep the divergence local and document it in a new report.

## Code conventions

- ESM imports use explicit `.js` extensions. No TypeScript.
- Use JSDoc on exported functions and keep comments/messages in the existing Vietnamese style where practical.
- Controllers validate and serialize; services own transactions/business rules; models own SQL. Keep money conversion in the money utils.
- Status/method values live in `src/constants/`; add new values there and keep DB CHECK constraints in sync.
- Prefer built-in `fetch` and `node:crypto`; avoid adding dependencies unless the task truly requires them.
