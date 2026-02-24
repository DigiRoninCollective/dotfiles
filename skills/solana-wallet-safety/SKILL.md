---
name: solana-wallet-safety
description: Enforces Solana wallet and private key safety patterns across all crypto projects
user-invocable: false
---

# Solana Wallet Safety

You MUST follow these rules when working on any project that handles Solana wallets, keypairs, tokens, or transactions.

## Hard Rules (Never Break)

1. **Never log or print private keys** — No `console.log`, `println!`, `tracing::info!`, `dbg!` or any output that includes keypair bytes, secret keys, or seed phrases
2. **Never hardcode private keys** — All keys must come from environment variables or encrypted storage (like Unlink's AES-GCM vault)
3. **Never commit `.env` files** — Verify `.gitignore` includes `.env*` before touching env files
4. **Always use environment variables for RPC endpoints** — Never hardcode `https://api.mainnet-beta.solana.com` or Helius URLs
5. **Never use `Keypair::from_bytes()` with inline byte arrays** — Keys must be loaded from secure sources

## Transaction Safety

- Always simulate transactions before sending (`simulateTransaction`)
- Check `err` field in simulation response before proceeding
- Use `skipPreflight: false` unless there's a specific reason not to
- For token operations, verify the mint address and decimals before constructing amounts
- When calculating token amounts, account for decimals: `amount * 10^decimals`
- Watch for arithmetic overflow in lamport/token math (especially in Rust with `checked_mul`, `checked_add`)

## RPC Safety

- Use commitment level `confirmed` or `finalized` for balance checks before transfers
- Never trust `processed` commitment for financial decisions
- Rate limit RPC calls — batch where possible
- Handle `429 Too Many Requests` gracefully with exponential backoff

## Network Awareness

- Always check which network (mainnet/devnet/testnet) before any transaction
- If `RPC_URL` contains `devnet` or `testnet`, allow test transactions
- If `RPC_URL` contains `mainnet`, require explicit user confirmation before any write operation
- Default to devnet if network is ambiguous

## Key Storage Patterns

### TypeScript (AiMev, pump.fun tooling)
```typescript
// GOOD
const keypair = Keypair.fromSecretKey(
  bs58.decode(process.env.SOLANA_PRIVATE_KEY!)
);

// BAD — never do this
const keypair = Keypair.fromSecretKey(new Uint8Array([1, 2, 3, ...]));
```

### Rust (Unlink, scout)
```rust
// GOOD
let key_bytes = std::env::var("SOLANA_PRIVATE_KEY")
    .map_err(|_| anyhow::anyhow!("SOLANA_PRIVATE_KEY not set"))?;

// BAD — never do this
let keypair = Keypair::from_bytes(&[1, 2, 3, ...]).unwrap();
```

## When Reviewing Code

Flag these patterns immediately:
- `Keypair` or `secretKey` near `console.log`, `println!`, or `dbg!`
- Hardcoded base58 strings that look like private keys (44-88 chars)
- Missing `.env` in `.gitignore`
- `unwrap()` on keypair operations in Rust
- Token amount calculations without decimal adjustment
