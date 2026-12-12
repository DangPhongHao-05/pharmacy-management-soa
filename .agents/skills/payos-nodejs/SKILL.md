---
name: payos-nodejs
description: ONLY use this skill when directly working on services, modules, or APIs related to payment workflows (creating VietQR payment links, querying/canceling transactions, verifying payment webhooks) using the Node.js SDK (@payos/node). Do not load this skill for general backend tasks that do not affect payments.
disable-model-invocation: false
---

# payOS Backend Payment Integration Rules (`@payos/node`)

## 1. SDK Lookup Strategy (Local-First)
- **Check local files first:** Before writing SDK code, inspect `node_modules/@payos/node/README.md` and TypeScript definition files (`.d.ts`) to ensure exact syntax for the installed version.
- **Web reference (only when checking workflows or payload schemas):** Use `webfetch` on:
  - Integration overview: https://payos.vn
  - Webhook payload schema: https://payos.vn
  - NodeJS SDK docs: https://payos.vn
  - *(Avoid fetching `https://payos.vn` as it is heavily JS-rendered and prone to parsing issues).*

## 2. Configuration & Data Constraints
- Requires Node.js >= 20 and 3 environment variables: `PAYOS_CLIENT_ID`, `PAYOS_API_KEY`, `PAYOS_CHECKSUM_KEY`.
- `orderCode`: Must be a unique positive integer (`int`).
- `amount`: Integer in VND.
- `description`: Max 25 characters; avoid Vietnamese diacritics (use ASCII) to prevent bank-side errors.

## 3. Mandatory Security & API Design Rules
- **Trust Webhooks only:** Never mark an order as paid based on `returnUrl` or client-side callbacks.
- **Signature verification:** Pass the exact parsed JSON body to `payos.webhooks.verify()`. Always use the verified object returned by `verify()` for business logic—never rely on raw, unverified request fields.
- **Idempotency:** Always check `orderCode` in the database before crediting balances or updating order status to prevent duplicate processing if payOS retries the webhook.
- **Fast acknowledgment:** The webhook endpoint must return HTTP `200` (with JSON `{ success: true }`) promptly after verification and recording.

## 4. Testing Environment
- payOS **does not provide a separate Sandbox environment**; all transactions run on real banking rails.
- For end-to-end testing, create orders with a small amount (e.g., `2000` VND) and prompt the developer to scan and pay via a real banking app.
