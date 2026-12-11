# AGENTS.md

## Purpose

This repository is a multi-service SOA project. Each service and client is a self-contained project with its own stack, commands, configuration, and possibly its own `AGENTS.md`. This root file defines only the shared operating rules. Read the nearest `AGENTS.md` and the project's `README` before changing code.

## Repository shape

- `services/<name>/` — one independently built/run service per folder.
- `frontend/<app>/` — client application(s).
- `docs/` — specifications, design notes, and decision records.
- `docs/report/` — dated reports for cross-folder blockers, gaps, and decisions.
- `database/` — database/schema documentation.
- There is no root build/test/lint runner and no CI/pre-commit config. Use the commands documented by the folder you are working in.

## Operating principles

- Work only inside the folder that owns the task (one service, one client, or the relevant shared doc). Do not modify another service, another client, shared docs, or database docs as a side effect.
- Read the closest `AGENTS.md` first, then the folder's `README`, config, lockfile, and relevant docs. Prefer executable config over prose when they disagree.
- Treat `docs/` and folder-level docs as the primary source of truth. If docs are incomplete, stale, or conflict with code/config, do not silently rewrite shared docs: record the conflict in a report and use the smallest verified local workaround.
- If a task needs a change outside your folder (missing API, contract change, schema change, dependency), do not make it. Implement the local workaround if possible and write a report for the owner.
- Do not change public contracts, database schemas, shared environment conventions, or cross-service payloads without a report and an explicit decision.
- Verify changes in the owning project. There is no root command that verifies everything.
- Do not commit secrets. Use `.env.example`, user-secrets, or local untracked files; never copy credentials into source, logs, reports, or new tracked files.

## Reporting protocol

Reports are the only intentional writes outside the owning folder. Put them in `docs/report/`.

- Filename: `docs/report/YYYY-MM-DD-<feature>-<topic>.md`.
- Write in Vietnamese to match the existing reports.
- One report = one problem. Link related reports instead of duplicating them.
- Include concrete evidence: file:line, route, request/response, DB constraint, or command output.
- Never include DB URLs, passwords, tokens, or other secrets.
- Do not rewrite old reports; add a new dated report.

Use this shape (same as existing `docs/report/*.md`):

````markdown
# <Báo cáo ...> — <chủ đề>

- **Ngày:** YYYY-MM-DD
- **Service/Folder:** <folder sở hữu>
- **Feature:** <feature>
- **Loại:** <blocker | missing-api | doc-conflict | environment | security | decision-needed>
- **Phạm vi thay đổi:** <folder được phép sửa>
- **Liên quan:** <route/file/doc>

---

## 1. Hiện tượng / bối cảnh

## 2. Bằng chứng

## 3. Ảnh hưởng

## 4. Cách xử lý tạm trong folder hiện tại

## 5. Đề xuất / cần chốt

## 6. Việc cần làm ở phần khác
````

## Shared conventions

- `.editorconfig`: UTF-8, LF, final newline.
- Keep naming, structure, comments, and error styles consistent with the folder you are editing.
- Service-specific rules belong in `services/<name>/AGENTS.md`; the root rules still apply on top.
