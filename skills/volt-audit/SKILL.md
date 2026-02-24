---
name: volt-audit
description: Autonomous codebase audit for volt-sage — scans Rust + TypeScript + agents, ranks findings CRITICAL to LOW, applies safe auto-fixes. Run with /volt-audit or /volt-audit --fix to also apply safe fixes.
---

# Volt-Audit — Dev Agent

Run the dev-agent against the full volt-sage codebase and report findings by priority.

**Announce at start:** "Running volt-audit on volt-sage."

## Steps

1. Change to the dev-agent directory:
   ```bash
   cd /home/zkronin/projects/volt-sage/agents/dev-agent
   ```

2. Run the appropriate command:
   - Standard audit: `npm run audit -- --local`
   - With Claude deep scan: `npm run audit`
   - With safe auto-fixes: `npm run audit:fix`
   - Local only (no API): `npm run audit -- --local`

3. Present the output to the user — CRITICAL findings first.

4. For any CRITICAL or HIGH findings, ask: "Want me to address any of these now?"

## Provider Cascade

- Claude API (primary — reads `ANTHROPIC_API_KEY` from env)
- Ollama fallback (if API key missing or offline)
- Local pattern scan (always runs regardless, use `--local` to run only this)

## What It Checks

| Area | Checks |
|------|--------|
| Rust | `.unwrap()`, `.expect()`, XOR encryption, `unsafe` blocks |
| TypeScript | `any` types, hardcoded secrets, unhandled promises, `console.log` |
| Agents | Wrong tool sets, missing provider fallbacks |
| Deps | `npm audit` vulnerabilities |

## Safe Auto-Fixes (`--fix` flag via `npm run audit:fix`)

Applied automatically:
- `cargo fmt` — Rust formatting
- `cargo clippy --fix` — safe Rust lints only
- `biome format` — TypeScript/JS formatting

Never touched automatically:
- Encryption logic
- DB schema
- Auth / ZK code
- `.env` files or secrets
