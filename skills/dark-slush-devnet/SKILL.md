---
name: dark-slush-devnet
description: Use when working on dark-slush devnet operations, checking status, starting services, or debugging the bot/matchmaker/fleet on devnet.
---

# dark-slush Devnet Operations

Project root: `/home/zkronin/projects/shielded-vault`
GitHub: `DigiRoninCollective/dark-slush` (private, branch: master)

## Key Addresses

| Item | Value |
|------|-------|
| Program ID | `SLSHazGqdw5dbm5Y5Lubq7qGfPUa26r8ww8DR8PZRvh` |
| GlobalConfig PDA | `7CC3wPP5BqtRFCX92n8cfq1x3LSvByVjLGZ3KCZqc8n` |
| Deployer keypair | `~/.config/solana/dark-slush-deployer.json` |
| USDC Mint (devnet) | `4zMMC9srt5Ri5X14GAgXhaHii3GnPAEERYPJgZJDncDU` |
| Switchboard SOL/USD | `9vnWLUfST18NmvH4d4LYpN5tiuEZEXTiKksB79YQzxJi` |
| RPC | `https://devnet.helius-rpc.com/?api-key=2cb451ff-d930-4027-989b-13afb13cbd9f` |

## Devnet Status Check

```bash
# RPC + current slot
solana slot --url https://devnet.helius-rpc.com/?api-key=2cb451ff-d930-4027-989b-13afb13cbd9f

# Program deployed
solana account SLSHazGqdw5dbm5Y5Lubq7qGfPUa26r8ww8DR8PZRvh \
  --url https://devnet.helius-rpc.com/?api-key=2cb451ff-d930-4027-989b-13afb13cbd9f

# GlobalConfig raw bytes
solana account 7CC3wPP5BqtRFCX92n8cfq1x3LSvByVjLGZ3KCZqc8n \
  --url https://devnet.helius-rpc.com/?api-key=2cb451ff-d930-4027-989b-13afb13cbd9f \
  --output json

# Oracle price live
solana account 9vnWLUfST18NmvH4d4LYpN5tiuEZEXTiKksB79YQzxJi \
  --url https://devnet.helius-rpc.com/?api-key=2cb451ff-d930-4027-989b-13afb13cbd9f

# Bot .env sanity
grep -E 'BOT_TOKEN|RPC_URL|SNOWBALL' /home/zkronin/projects/shielded-vault/bot/.env
```

## Starting Services

```bash
# Bot only
cd /home/zkronin/projects/shielded-vault && node bot/slushy-bot.mjs

# Matchmaker API (PORT=3002, epoch=30s)
cd /home/zkronin/projects/shielded-vault && node matchmaker/api/index.mjs

# Both via tmux (recommended)
tmux new-session -d -s slush -x 220 -y 50
tmux send-keys -t slush "cd /home/zkronin/projects/shielded-vault && node bot/slushy-bot.mjs" Enter
tmux split-window -t slush -h
tmux send-keys -t slush "cd /home/zkronin/projects/shielded-vault && node matchmaker/api/index.mjs" Enter
tmux attach -t slush
```

## GlobalConfig Borsh Layout

Manual decode offsets for `solana account ... --output json` base64 data:

| Bytes | Field |
|-------|-------|
| 0-7 | discriminator |
| 8-39 | admin pubkey |
| 40-71 | operator pubkey |
| 72 | paused (bool) |
| 73-74 | fee_bps (u16 LE) |
| 75-106 | oracle_feed_id |
| 107-154 | allowed_tiers [u64;6] |
| 155 | protocol_version |
| 156-163 | proof_count (u64 LE) |
| 164 | bump |

## Dark Launch Platform (Phase 1)

SlushyBot `/launch` command -> matchmaker API:

```
POST  http://localhost:3002/launch/queue
GET   http://localhost:3002/launch/status/:trackingId
```

## Phase 2+3 Endpoints

### Phase 2: Sniping & Vesting

```
POST  /sniper/reserve
POST  /sniper/confirm
GET   /sniper/slots/:trackingId
GET   /sniper/revenue
POST  /vest/create
GET   /vest/:scheduleId
GET   /vest/user/:chatId
POST  /vest/cancel/:scheduleId
```

### Phase 3: Certification, Auctions, SaaS, Feeds, & Intel

```
POST  /cert/issue
GET   /cert/:certId
GET   /cert/launch/:trackingId
GET   /certs
POST  /auction/open
POST  /auction/bid
POST  /auction/close/:id
GET   /auction/:id
GET   /auctions
POST  /saas/register
POST  /saas/capture
GET   /saas/dashboard/:clientId
GET   /saas/revenue
POST  /feed/price
GET   /feed/latest/:tokenMint
GET   /feed/arb
POST  /feed/subscribe
GET   /intel/patterns/:tokenSymbol
POST  /intel/launch
```

## SlushyBot Commands

```
/launch                  - Queue token for dark launch
/launch_status <id>      - Check launch status
/vest                    - Create vesting schedule
/vest_status <id>        - Check vesting progress
/certify                 - Issue launch certificate
/cert_check <id>         - Verify certificate
/bid <id> <amount>       - Place auction bid
/auction_status <id>     - Check auction status
```

## Known Gotchas

- **GPG in non-TTY**: use `git -c commit.gpgsign=false commit ...`
- **Bot 409**: another instance already running (kill it first)
- **Bot 404**: bot token invalid or revoked
- **proof_count = 390625000**: deserialization bug — deployed uses `[u64;6]` layout, code expects `[u64;4]`; actual value is 8
- **BPF/SBF LLVM bug**: never use >3 sequential `[u8;32]` Anchor instruction params — use a single packed `[u8;256]` and unpack in the function body
- **anchor test**: always use `--skip-build`; Rust 1.90.0 breaks anchor-syn IDL generation
- **Poseidon**: on-chain program uses `Endianness::BigEndian` — commitment bytes must be BE
- **IDL account**: use `anchor idl init` (not `upgrade`) when IDL account does not exist yet
- **Cargo patches**: `taceo-poseidon2` and `base64ct` are vendored from `../dev/ZCDOS/vendor/`
- **Wallet**: deployer = `~/.config/solana/dark-slush-deployer.json` (chmod 600); upgrade authority = `DSzK4hi2KZ2xUP5C6hne7oKWDzVZgEsLuYYNUSFDRsm3`
