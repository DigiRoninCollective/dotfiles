---
name: anchor-account-verify
description: Use when modifying TransactionInstruction keys arrays in JS/TS that call Anchor programs — verifies account ordering matches the Rust struct exactly
---

# Anchor Account Ordering Verification

Verify that JavaScript TransactionInstruction `keys[]` arrays match the Rust Anchor accounts struct field order exactly.

**Why this matters:** Anchor deserializes accounts by position, not by name. If the JS keys array has accounts in a different order than the Rust struct, the program will either fail with a cryptic error or — worse — silently use the wrong account for the wrong purpose.

**Announce at start:** "Verifying Anchor account ordering for the modified instruction."

## When to Trigger

This skill MUST run whenever you:
- Add or modify a `TransactionInstruction` with `keys: [...]` in any JS/MJS file
- Add a new account to an Anchor accounts struct in Rust
- Modify account ordering in an Anchor struct
- Create a new relayer or bot module that submits transactions

## The Verification Process

### Step 1: Identify the Instruction

Find which Anchor instruction the JS code is calling. The discriminator identifies it:

| Instruction | Discriminator | Accounts Struct |
|-------------|---------------|-----------------|
| `deposit` | `SHA256("global:deposit")[0:8]` | `Deposit` |
| `withdraw` | `[183, 18, 70, 156, 148, 109, 161, 34]` | `Withdraw` |
| `settle_match` | `SHA256("global:settle_match")[0:8]` | `SettleMatch` |
| `deposit_usdc` | `SHA256("global:deposit_usdc")[0:8]` | `DepositUsdc` |

### Step 2: Read the Rust Struct

Read the corresponding `#[derive(Accounts)]` struct from `programs/shielded-vault/src/lib.rs`. The field order defines the expected account order.

**Current structs (as of 2026-02-18):**

```
Withdraw (lib.rs:687-711):
  1. vault       (mut, PDA)
  2. nullifier   (init, mut, PDA)
  3. recipient   (mut, UncheckedAccount)
  4. relayer     (mut, Signer)
  5. config      (PDA, read-only)
  6. system_program
```

```
Deposit (lib.rs:~660):
  1. vault       (mut, PDA)
  2. depositor   (mut, Signer)
  3. system_program
```

### Step 3: Compare JS keys Array

For each `TransactionInstruction` in the modified file:

1. List the JS keys in order
2. List the Rust struct fields in order
3. Verify 1:1 positional match
4. Verify `isSigner`, `isWritable` match the Rust attributes:
   - `Signer<'info>` → `isSigner: true`
   - `#[account(mut)]` → `isWritable: true`
   - `Program<'info, System>` → both false
   - PDA without `mut` → `isWritable: false`
   - PDA with `init` or `mut` → `isWritable: true`

### Step 4: Check All Files That Build This Instruction

Multiple files may build the same instruction. Check all of them:

```bash
# Find all files that build withdraw instructions
grep -rn 'WITHDRAW_DISC\|withdraw.*Discriminator\|183.*18.*70' bot/ relayer/ matchmaker/ --include='*.mjs' --include='*.js'
```

**Every instance must have identical account ordering.**

## Known dark-slush Instruction Locations

| Instruction | Files |
|-------------|-------|
| `withdraw` | `relayer/index.mjs`, `relayer/batch-relay.mjs`, `tests/shielded-vault.js` |
| `deposit` | `bot/orchestrator.mjs` (orchestrateSell, orchestrateSellFromBurner) |
| `deposit_usdc` | `bot/orchestrator.mjs` (orchestrateBuy) |
| `settle_match` | `matchmaker/settler.mjs` |

## Common Mistakes

| Mistake | Consequence |
|---------|-------------|
| Missing account | Anchor error: "insufficient accounts" |
| Wrong order | Anchor reads wrong account for wrong field — unpredictable behavior |
| Missing `isSigner: true` | Transaction signature verification fails |
| Missing `isWritable: true` | Runtime error when program tries to modify read-only account |
| Config PDA forgotten | Common with newer structs — Anchor silently uses next account |

## Quick Bash Check

```bash
# Extract keys from JS and compare with Rust struct order
# For withdraw instruction:
echo "=== Rust struct order (Withdraw) ==="
grep -A 25 'pub struct Withdraw' programs/shielded-vault/src/lib.rs | grep 'pub ' | awk '{print NR, $2}'

echo "=== JS keys order (relayer/index.mjs) ==="
grep -A 20 'keys:' relayer/index.mjs | grep 'pubkey' | head -6

echo "=== JS keys order (relayer/batch-relay.mjs) ==="
grep -A 20 'keys:' relayer/batch-relay.mjs | grep 'pubkey' | head -6
```

## Output

After verification, report:
- **MATCH** — all JS keys arrays match Rust struct order with correct flags
- **MISMATCH** — ordering or flags differ (specify which file and which account)
- **MISSING** — account present in Rust struct but absent from JS keys

If MISMATCH or MISSING, do NOT proceed with the commit until fixed.
