---
name: siege
description: Pincer-movement audit — dispatches parallel agents from opposite directions (JS top-down + Rust bottom-up) to find bugs that sequential passes miss. Invoke with /siege <area> or /siege to see areas.
---

# Siege — Parallel Pincer Audit

Two-phase parallel audit: recon agents map the codebase from opposite directions, then cross-reference agents find mismatches. Catches structural bugs (wrong offsets, endianness, missing accounts) that sequential JS-only audits miss.

**Announce at start:** "Running siege on [area name]."

## Tiered Model Stack

Each agent does what it's shaped for. No model wastes capacity on work beneath it.

| Phase | Agent | Model | Job |
|-------|-------|-------|-----|
| Phase 1 | R1: Rust Recon | **Sonnet** | Exhaustive structured extraction of Rust source — instructions, accounts, byte offsets, constraints. Verbose and thorough by nature. |
| Phase 1 | R2: JS Recon | **Sonnet** | Map every JS instruction builder — accounts, data layout, error handling. Same verbosity, different direction. |
| Phase 2 | Alpha: JS logic audit | **Haiku** | Top-down pass on JS files. Apprentice framing — reports what it traced and where it lost the thread. |
| Phase 2 | Beta: Structural match | **Haiku** | Bottom-up diff of JS builders against Sonnet's Rust map. Reports VERIFIED matches and UNCERTAIN mismatches. |
| Phase 3 | Synthesis | **Opus** | Receives Haiku's blur zones. Goes deep only where Haiku flagged uncertainty. Fixes all REAL findings. |

**Why this works:** Sonnet's natural verbosity is an asset for source mapping — it over-explains which benefits downstream agents. Haiku finds obvious bugs fast and, critically, **maps its own uncertainty** so Opus doesn't re-read what's already clear. Opus targets the fog directly.

## Why Siege > Sequential Ralph

| Sequential Ralph | Parallel Siege |
|-----------------|----------------|
| JS-only perspective, 4-6 passes | JS + Rust perspectives, 2 rounds |
| Each pass re-reads the same files | Each agent reads only its scope |
| ~600K-900K tokens per area | ~300K tokens per area (tiered models) |
| Misses Rust↔JS structural mismatches | Catches them in round 1 |
| Agents fake certainty | Agents report their blur zones |

## How It Works

```dot
digraph siege {
    rankdir=TB;

    subgraph cluster_phase1 {
        label="Phase 1: RECON (parallel, Sonnet)";
        style=dashed;
        "R1: Map Rust source" [shape=box];
        "R2: Map JS builders" [shape=box];
    }

    subgraph cluster_phase2 {
        label="Phase 2: CROSS-REFERENCE (parallel, Haiku)";
        style=dashed;
        "Alpha: JS logic audit (top-down)" [shape=box];
        "Beta: Rust→JS structural match (bottom-up)" [shape=box];
    }

    subgraph cluster_phase3 {
        label="Phase 3: SYNTHESIS (Opus)";
        "Collect blur zones from Alpha + Beta" [shape=box];
        "Merge + dedupe findings" [shape=box];
        "Triage: REAL / FP / DEFERRED" [shape=box];
        "Fix all REAL (severity order)" [shape=box];
        "Run tests" [shape=diamond];
        "Commit" [shape=box];
    }

    "R1: Map Rust source" -> "Alpha: JS logic audit (top-down)";
    "R1: Map Rust source" -> "Beta: Rust→JS structural match (bottom-up)";
    "R2: Map JS builders" -> "Alpha: JS logic audit (top-down)";
    "R2: Map JS builders" -> "Beta: Rust→JS structural match (bottom-up)";
    "Alpha: JS logic audit (top-down)" -> "Collect blur zones from Alpha + Beta";
    "Beta: Rust→JS structural match (bottom-up)" -> "Collect blur zones from Alpha + Beta";
    "Collect blur zones from Alpha + Beta" -> "Merge + dedupe findings";
    "Merge + dedupe findings" -> "Triage: REAL / FP / DEFERRED";
    "Triage: REAL / FP / DEFERRED" -> "Fix all REAL (severity order)";
    "Fix all REAL (severity order)" -> "Run tests";
    "Run tests" -> "Commit" [label="pass"];
    "Run tests" -> "Fix all REAL (severity order)" [label="fail — fix regressions"];
}
```

## Invocation

- `/siege` — List all workflow areas from manifest
- `/siege <area>` — Run pincer audit on that area

## Step 1: Load Manifest

Same manifest as ralph: `docs/ralph-manifest.json`. If no area given, print the table.

## Step 2: Phase 1 — RECON (dispatch in parallel, Sonnet)

Dispatch TWO **Sonnet** Explore agents **simultaneously** using parallel Task calls.

### Agent R1: Rust Recon (Sonnet)

```
You are mapping the on-chain Solana program for the dark-slush codebase
at /home/zkronin/projects/shielded-vault.

Read these files IN FULL:
- programs/shielded-vault/src/lib.rs
- programs/shielded-vault/src/sb_feed.rs
- programs/shielded-vault/src/verifying_key.rs (skim — just note the VK format)
- programs/shielded-vault/src/match_verifying_key.rs (skim)

For EVERY instruction defined in the program, produce a structured map:

INSTRUCTION: [name]
  Discriminator: SHA256("global:[name]")[0..8]
  Accounts (in order):
    1. [name] — [type] — mut:[yes/no] — signer:[yes/no] — seeds:[...] or "none"
    2. ...
  Data layout (after 8-byte discriminator):
    [offset]: [field_name] — [type] — [byte_size] — [encoding: LE/BE]
    ...
  Validation:
    - [constraint or require! check]
    ...
  Notes: [any cross-references, endianness conventions, oracle parsing, etc.]

Also document:
- The Poseidon endianness (Endianness::BigEndian or LittleEndian in hashv calls)
- The Vault struct field layout with exact byte offsets (Borsh serialization)
- The PairVault struct field layout
- Any other account struct layouts
- Error codes and what triggers them

Where you are uncertain about a field, encoding, or constraint — say so explicitly.
Mark uncertain items with [UNCERTAIN: reason]. Do not guess and present it as fact.
Be EXHAUSTIVE. This map is consumed by audit agents in the next phase.
```

### Agent R2: JS Recon (Sonnet)

```
You are mapping all JavaScript TransactionInstruction builders in the dark-slush
codebase at /home/zkronin/projects/shielded-vault.

Search for and read EVERY file that creates a TransactionInstruction. At minimum check:
- bot/orchestrator.mjs
- relayer/batch-relay.mjs
- relayer/index.mjs
- matchmaker/settler.mjs
- scripts/devnet-demo.mjs
- scripts/deploy.mjs
- scripts/init-config.mjs
- scripts/init-pools.mjs
- tests/pair-vault.js
- tests/test-match-settle.mjs
- tests/shielded-vault.js

Also grep for: new TransactionInstruction, program.methods, disc(

For each instruction builder found, produce a structured map:

BUILDER: [function_name] in [file:line]
  Instruction: [which on-chain instruction it calls]
  Accounts (in order):
    1. [variable_name] — mut:[yes/no] — signer:[yes/no] — [how derived: PDA seeds / param / hardcoded]
    2. ...
  Data layout:
    [offset]: [field] — [byte_size] — [encoding: LE/BE/hex]
    ...
  Error handling: [try/catch? what happens on failure?]
  Notes: [anything unusual]

FOCUS on the area files: [AREA FILES FROM MANIFEST]
But also map ALL other instruction builders for cross-reference completeness.

Where you are uncertain about an encoding, derivation, or ordering — say so explicitly.
Mark uncertain items with [UNCERTAIN: reason]. Do not guess and present it as fact.
Be EXHAUSTIVE. This map is consumed by audit agents in the next phase.
```

**IMPORTANT:** Both R1 and R2 use `model: "sonnet"`. Dispatch them in a SINGLE message with two parallel Task calls.

## Step 3: Phase 2 — CROSS-REFERENCE (dispatch in parallel, Haiku)

Wait for Phase 1 to complete. Capture both outputs. Then dispatch TWO **Haiku** agents **simultaneously**, feeding them the recon data.

**Before dispatching:** Extract any `[UNCERTAIN]` markers from R1/R2 outputs and include them in the Alpha/Beta prompts so the agents know where the recon itself was fuzzy.

### Agent Alpha: Top-Down JS Audit (Haiku)

```
You are performing a top-down security audit of the [AREA NAME] workflow
in the dark-slush (shielded-vault) codebase at /home/zkronin/projects/shielded-vault.

You have the Rust program map from recon (below). Use it as ground truth
when checking JS code correctness.

=== RUST RECON (from R1) ===
[PASTE R1 OUTPUT HERE]
===

Focus on these JS files:
[AREA FILES FROM MANIFEST]

Audit to your ability for:
1. Logic bugs: off-by-one, wrong operators, BigInt/number confusion, sign errors
2. Race conditions: async read-then-write without atomicity
3. Resource leaks: unclosed connections, growing Maps without bounds
4. Error propagation: swallowed errors, missing await, unhandled rejections
5. Cryptographic issues: weak randomness, nonce reuse, field overflow
6. DoS vectors: unbounded arrays, missing limits
7. Data integrity: NaN/undefined flowing into critical paths
8. Concurrency: shared mutable state across async boundaries
9. Network: missing timeouts, retry gaps
10. Display correctness: do numbers shown to users match on-chain reality?

**Reporting format — use three confidence levels:**

CONFIRMED [severity]: [file:line] — [description] — [fix]
  Use when you traced the full logic and are certain this is a bug.

UNCERTAIN [severity]: [file:line] — [what looks off] — [what you couldn't fully trace]
  Use when something feels wrong but the logic got blurry — async state machines,
  cross-file interactions, cryptographic constraints you couldn't fully verify.
  Tell us what you DID understand and exactly where you lost the thread.
  This is as valuable as a CONFIRMED finding. Do not skip it.

CANNOT VERIFY: [file:line] — [what needs deeper expertise]
  Use for things that require Rust source verification, ZK circuit knowledge,
  or Solana internals beyond what the recon map covers.

The blur report is as valuable as the bug report. We are going in behind you with
a deeper pass — your uncertainty map tells us exactly where to focus.
Do not upgrade UNCERTAIN to CONFIRMED to sound more authoritative.
```

### Agent Beta: Bottom-Up Structural Match (Haiku)

```
You are performing a bottom-up structural verification of the [AREA NAME] workflow
in the dark-slush (shielded-vault) codebase at /home/zkronin/projects/shielded-vault.

You have BOTH the Rust program map and the JS builder map from recon.

=== RUST RECON (from R1) ===
[PASTE R1 OUTPUT HERE]
===

=== JS RECON (from R2) ===
[PASTE R2 OUTPUT HERE]
===

For EACH instruction used in the area's JS files, verify to your ability:
1. **Account order** — must match Rust struct EXACTLY (Anchor deserializes positionally)
2. **Account mutability** — isWritable must match #[account(mut)]
3. **Signer status** — isSigner must match Signer<'info>
4. **PDA seeds** — byte encoding, endianness, all seed components present
5. **Data layout** — discriminator + args in correct order, correct byte widths
6. **Missing accounts** — every account in Rust struct must appear in JS keys array
7. **Extra accounts** — no accounts in JS that aren't in Rust struct
8. **Wrong keys** — wrong pubkeys (e.g., Pyth where Switchboard expected)
9. **Encoding** — BigInt endianness must match on-chain Poseidon convention
10. **Vault/account data parsing** — field offsets must match Borsh serialization order

**Reporting format — use three confidence levels:**

VERIFIED: [file:line] — [what was confirmed] — one line
  Use when JS and Rust match exactly and you traced it completely.

MISMATCH [severity]: [file:line] — [what Rust expects] vs [what JS provides] — [fix]
  Use when you found a clear discrepancy you can fully describe.

UNCERTAIN: [file:line] — [what looks off] — [what you couldn't fully resolve]
  Use when the recon maps conflict, an encoding is ambiguous, or the derivation
  logic got too complex to trace completely. Tell us what you DID verify and
  where you lost confidence. Do not paper over it.

Beta structural findings carry high confidence when VERIFIED or MISMATCH.
When UNCERTAIN — say so. We are going in behind you.
```

**IMPORTANT:** Both Alpha and Beta use `model: "haiku"`. Dispatch them in a SINGLE message with two parallel Task calls.

## Step 4: Collect Blur Zones

Before merging findings, extract the intelligence from Haiku's uncertainty reports:

**Blur zone table:**
| Agent | File:Line | What was traced | Where it got blurry |
|-------|-----------|-----------------|---------------------|
| Alpha | orchestrator.mjs:439 | Async state transition starts | Lost thread at re-entrancy boundary |
| Beta | batch-relay.mjs:90 | Byte offset math | Couldn't verify against live Rust struct |

This table is the brief for Opus in Phase 3. Opus reads only the blur zones — not the full files.

## Step 5: Merge + Dedupe

Collect CONFIRMED and MISMATCH findings from Alpha and Beta. Create a unified table:

| # | Source | Confidence | Sev | File:Line | Issue | Fix |
|---|--------|-----------|-----|-----------|-------|-----|
| 1 | Beta | MISMATCH | CRIT | orchestrator.mjs:468 | Vault parser wrong offsets | Use correct Borsh layout |
| 2 | Alpha | CONFIRMED | HIGH | orchestrator.mjs:137 | oraclePrice falsy check | Use ?? instead of \|\| |
| 3 | Both | CONFIRMED | MED | trade-intelligence.mjs:121 | Hardcoded price | Use oracle |

**Dedupe rules:**
- If Alpha and Beta found the same issue → merge, note "found by both"
- If they disagree on severity → use the higher severity
- Beta MISMATCH findings are high-confidence (Rust is source of truth)
- UNCERTAIN findings go to the blur zone table, not this table

## Step 6: Triage (with Opus targeting blur zones)

For CONFIRMED/MISMATCH findings, triage directly:
- **REAL** — Verified bug. Fix.
- **FALSE POSITIVE** — Not actually a bug. Skip.
- **DEFERRED** — Real but out of scope. Note it.

For UNCERTAIN findings, **dispatch Opus** to investigate blur zones specifically:

```
You are investigating specific areas that a prior audit pass flagged as uncertain.
Do not re-audit the whole codebase — focus only on these locations:

[BLUR ZONE TABLE]

For each: read the flagged code, trace the full logic, and determine:
- Is this a real bug? If so, file/line/severity/fix.
- Is it a false positive? Explain why.
- Is it genuinely ambiguous? What additional context would resolve it?
```

This is where Opus earns its cost — targeted deep reasoning on exactly what Haiku couldn't resolve.

## Step 7: Fix All REAL Findings

Fix in severity order: CRITICAL → HIGH → MEDIUM → LOW.
Minimal changes. Hardening, not refactoring.

## Step 8: Run Tests

```bash
node tests/test-whatever.mjs   # area test
node scripts/test-all.mjs       # global tests
```

Both must pass. Fix regressions before committing.

## Step 9: Commit

```
harden: siege [area-name] — [count] fixes across [count] files

[SOURCE]: [SEVERITY]: [one-line description]
...

Co-Authored-By: Claude Opus 4.6 <noreply@anthropic.com>
```

## Step 10: Update Manifest

Update the area's status in `docs/ralph-manifest.json`:

```json
"status": "siege-complete"
```

## Termination

Siege is a single-sweep operation — no re-audit loop. The pincer approach
is designed to catch everything in one pass. If the user wants a follow-up,
they can run `/ralph <area>` for iterative cleanup or `/siege <area>` again.

Announce when done:

```
Siege complete on [area].
  Confirmed: [count] findings fixed
  Blur zones investigated: [count]
  Deferred: [list]
```

## Red Flags

**Never:**
- Run Phase 2 before Phase 1 completes (agents need the recon maps)
- Skip Beta (the whole point is the structural cross-reference)
- Skip blur zone collection (UNCERTAIN reports are half the value)
- Fix false positives
- Commit without running tests
- Upgrade Haiku's UNCERTAIN to CONFIRMED yourself without reading the code
- Run siege on multiple areas simultaneously (one area at a time)

**If blocked:**
- If R1 can't read Rust source, fall back to ralph (JS-only)
- If an agent returns garbage, re-dispatch with more specific scope
- If Alpha and Beta conflict: trust Beta for structural issues, Alpha for logic issues
- If blur zones are too numerous, prioritize by CRITICAL/HIGH severity

## When to Use Siege vs Ralph

| Use Siege | Use Ralph |
|-----------|-----------|
| First audit of an area | Follow-up after siege |
| Areas touching on-chain instructions | Pure off-chain logic (bot UX, trade intel) |
| After Rust program changes | After JS-only changes |
| When token budget matters | When you want iterative deepening |

## Integration

- **Manifest:** Same `docs/ralph-manifest.json` as ralph
- **Test runner:** `scripts/test-all.mjs`
- **Pre-commit hook:** Tests run automatically
- **ZK circuit audit:** If siege touches commitment/proof code, also run `/zk-circuit-audit`
- **Solana wallet safety:** If siege touches wallet/key code, also run `/solana-wallet-safety`
- **Ralph follow-up:** After siege, run `/ralph <area>` for iterative cleanup of remaining LOWs
