---
name: ralph
description: Use when hardening a specific workflow area of the codebase — runs iterative deep audit loops (audit, fix, re-audit) until the area is clean. Invoke with /ralph <area> or /ralph to see available areas.
---

# Ralph — Iterative Deep Audit Loop

Systematically harden a workflow area by looping: audit -> fix -> test -> re-audit -> fix -> repeat until clean.

**Announce at start:** "Running ralph on [area name]. Pass 1 starting."

## How It Works

```dot
digraph ralph {
    "Load manifest" [shape=box];
    "Dispatch Opus audit agent" [shape=box];
    "Triage findings (real vs false positive)" [shape=box];
    "Any real findings?" [shape=diamond];
    "Fix all real findings" [shape=box];
    "Run tests" [shape=diamond];
    "Fix test failures" [shape=box];
    "Commit pass N" [shape=box];
    "Increment pass counter" [shape=box];
    "Area clean" [shape=doublecircle];

    "Load manifest" -> "Dispatch Opus audit agent";
    "Dispatch Opus audit agent" -> "Triage findings (real vs false positive)";
    "Triage findings (real vs false positive)" -> "Any real findings?";
    "Any real findings?" -> "Area clean" [label="no real findings"];
    "Any real findings?" -> "Fix all real findings" [label="yes"];
    "Fix all real findings" -> "Run tests";
    "Run tests" -> "Commit pass N" [label="pass"];
    "Run tests" -> "Fix test failures" [label="fail"];
    "Fix test failures" -> "Run tests";
    "Commit pass N" -> "Increment pass counter";
    "Increment pass counter" -> "Dispatch Opus audit agent" [label="re-audit"];
}
```

## Invocation

- `/ralph` — List all workflow areas from manifest
- `/ralph <area>` — Start ralph loop on that area
- `/ralph <area> --pass N` — Resume from pass N (if context was lost)

## Step 1: Load Manifest

Read the project's `docs/ralph-manifest.json`. It defines:

```json
{
  "areas": {
    "area-name": {
      "name": "Human-readable name",
      "files": ["path/to/file1.mjs", "path/to/file2.mjs"],
      "test_cmd": "node tests/test-something.mjs",
      "description": "What this area covers",
      "status": "untouched | N-pass complete"
    }
  }
}
```

If no area argument given, print the table:

```
Available ralph targets:
  swap-pipeline    3-pass complete   Order matching, proof gen, settlement
  buy-flow         untouched         USDC deposit, pair vault, pricing
  deposit-intake   partial           HD derivation, hop chain, vault deposit
  ...
```

## Step 2: Dispatch Audit Agent

Use the Task tool to dispatch an **Opus** Explore agent with this exact prompt structure:

```
Perform a THOROUGH security and correctness audit of the [AREA NAME] workflow
in the dark-slush (shielded-vault) codebase. This is pass [N] — look for
issues the previous [N-1] passes may have missed or introduced.

Focus on these files:
[LIST FROM MANIFEST]

Look for:
1. Logic bugs: off-by-one, wrong operators, BigInt/number confusion
2. Race conditions: async read-then-write without atomicity
3. Resource leaks: unclosed connections, growing Maps without bounds
4. Error propagation: swallowed errors, missing await, unhandled rejections
5. Cryptographic issues: weak randomness, nonce reuse, field overflow
6. DoS vectors: unbounded arrays, missing limits, CPU-intensive ops
7. Data integrity: NaN/undefined flowing into critical paths
8. Concurrency: shared mutable state across requests
9. Network: missing error handling, reconnection gaps
10. Solana-specific: tx size limits, compute budget, rent exemption

For each issue: file, line, severity (CRITICAL/HIGH/MEDIUM/LOW), impact, fix.
Read ALL listed files. Be extremely thorough.
```

**IMPORTANT:** Always use `model: "opus"` for audit agents. Opus catches deeper issues.

## Step 3: Triage Findings

For each finding, classify:

- **REAL** — Verified bug or vulnerability. Will fix.
- **FALSE POSITIVE** — Not actually a bug (e.g., intentional design). Skip.
- **DEFERRED** — Real but needs Rust source verification or is out of scope. Note it.

**Rules:**
- Read the actual code before classifying. Don't trust the agent's line numbers blindly.
- If unsure, assume REAL and investigate.
- Don't fix false positives — that introduces bugs.

## Step 4: Fix All Real Findings

Fix findings in severity order: CRITICAL -> HIGH -> MEDIUM -> LOW.

For each fix:
- Read the file
- Make the minimal change
- Don't over-engineer (this is hardening, not refactoring)

## Step 5: Run Tests

Run the area's test command from the manifest:

```bash
node tests/test-whatever.mjs
```

Then also run the global test runner:

```bash
node scripts/test-all.mjs
```

**Both must pass.** If tests fail, fix the failures before committing.

## Step 6: Commit

Commit format:

```
harden: ralph [area-name] pass [N] — [count] fixes across [count] files

[SEVERITY]: [one-line description per fix]
...

Co-Authored-By: Claude Opus 4.6 <noreply@anthropic.com>
```

## Step 7: Update Manifest Status

After committing, update the area's `status` field in `docs/ralph-manifest.json`:

```json
"status": "N-pass complete"
```

## Step 8: Re-Audit (Loop)

Go back to Step 2 with pass N+1. The re-audit specifically looks for:
- Bugs **introduced** by the fixes in pass N
- Issues that were obscured by the now-fixed code
- Deeper logic issues that only become visible after surface issues are resolved

## Termination

The loop ends when the audit agent returns:
- Zero CRITICAL or HIGH findings
- Only LOW findings or false positives
- Or the same findings that were already classified as DEFERRED

When terminating, announce:

```
Ralph complete on [area]. [total passes] passes, [total fixes] fixes.
Deferred: [list any deferred items]
```

## Red Flags

**Never:**
- Skip the re-audit after fixing (the whole point is the loop)
- Fix false positives (introduces new bugs)
- Commit without running tests
- Use a non-Opus model for audit (misses too much)
- Ralph an area without reading the manifest first
- Batch fixes across multiple areas in one pass (one area at a time)

**If blocked:**
- If a finding needs Rust source verification, mark DEFERRED and continue
- If tests fail after fixes, prioritize fixing the regression over new findings
- If the audit agent returns garbage, re-dispatch with more specific instructions

## Integration

- **Test runner:** `scripts/test-all.mjs` — always run after fixes
- **Pre-commit hook:** Tests run automatically on commit
- **ZK circuit audit:** If ralph touches commitment/proof code, also run `/zk-circuit-audit`
- **Solana wallet safety:** If ralph touches wallet/key code, also run `/solana-wallet-safety`
