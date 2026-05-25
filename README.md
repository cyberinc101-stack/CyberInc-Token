# CyberInc — CYBER Token Deployment Guide

Everything you need to deploy the CYBER SPL token on Solana.

---

## Required Tools — Install These First

### 1. Solana CLI
The official Solana command-line tool. Used to create wallets and deploy.

**macOS / Linux:**
```bash
sh -c "$(curl -sSfL https://release.solana.com/stable/install)"
```
**Windows:**
Download installer from:
https://github.com/solana-labs/solana/releases/latest
(download `solana-install-init-x86_64-pc-windows-msvc.exe`)

Verify install:
```bash
solana --version
```

---

### 2. SPL Token CLI
Used to create and manage Solana tokens.

```bash
cargo install spl-token-cli
```

If you don't have Cargo (Rust):
```bash
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
```
Then restart your terminal and run the cargo command above.

Verify:
```bash
spl-token --version
```

---

### 3. Node.js 18+ (for metadata only)
https://nodejs.org/en/download

Verify:
```bash
node --version
```

---

## Deployment Steps

### Step 1 — Deploy CYBER Token

```bash
cd scripts
chmod +x *.sh
./1_deploy_cyber_token.sh devnet        # test on devnet first
```

When you're ready for real mainnet:
```bash
./1_deploy_cyber_token.sh mainnet-beta  # costs real SOL (~0.5 SOL)
```

This will:
- Create your deployer wallet (saved to `~/.config/solana/cyberinc-deployer.json`)
- Create the CYBER mint with 9 decimals
- Mint 1,000,000,000 CYBER
- Distribute to allocation wallets (public_sale, ecosystem, team, reserve)
- Permanently disable the mint (fixed supply forever)
- Save mint address to `cyber_mint_address.txt`

---

### Step 2 — Add Logo & Metadata

Before running this step you need to:

1. **Upload your logo** (PNG, square, 512x512px recommended) to IPFS or Arweave:
   - IPFS (free): https://www.pinata.cloud
   - Arweave (permanent): https://www.arweave.org

2. **Update `metadata/cyber_metadata.json`**:
   - Replace `YOUR_IPFS_OR_ARWEAVE_LOGO_URI_HERE` with your logo URL

3. **Upload `cyber_metadata.json`** to IPFS/Arweave and copy the URI

4. **Update `metadata/add_metadata.js`**:
   - Replace `YOUR_IPFS_OR_ARWEAVE_URI_HERE` with the metadata JSON URI

Then run:
```bash
cd scripts
./2_add_metadata.sh devnet
```

---

### Step 3 — Verify Everything

```bash
cd scripts
./3_verify_token.sh devnet
```

Checks:
- Total supply = 1,000,000,000
- All allocations correct
- Mint authority disabled

---

### Step 4 — Manual Burn (when needed)

To burn tokens from the reserve wallet:
```bash
cd scripts
./4_burn_cyber.sh 1000000 devnet    # burns 1M CYBER
```

Burns are logged to `burn_log.txt`.

---

## Wallet Files (KEEP THESE SAFE)

After deployment, back up these files immediately:

```
~/.config/solana/cyberinc-deployer.json   ← main deployer keypair
wallets/public_sale_wallet.json           ← 400M CYBER
wallets/ecosystem_wallet.json             ← 300M CYBER
wallets/team_wallet.json                  ← 200M CYBER
wallets/reserve_wallet.json               ← 100M CYBER
cyber_mint_address.txt                    ← your token's address
```

**Losing these files = losing access to your tokens. Back them up encrypted.**

---

## After Deployment — Next Steps

1. **View on Solana Explorer**
   https://explorer.solana.com/address/YOUR_MINT_ADDRESS

2. **Add to Jupiter (for swaps)**
   https://station.jup.ag/partners/token-list

3. **Create a Raydium liquidity pool**
   https://raydium.io/liquidity/create/

4. **List on CoinGecko / CoinMarketCap**
   https://www.coingecko.com/en/coins/new
   https://coinmarketcap.com/request/

5. **Add CYBER mint address to your Flutter wallet**
   Replace `YOUR_CYBER_MINT_ADDRESS_HERE` in:
   `lib/services/solana_wallet_service.dart`

---

## Costs (approximate)

| Action | Cost |
|---|---|
| Deploy on devnet | Free (test tokens) |
| Deploy on mainnet | ~0.5 SOL |
| Add metadata | ~0.015 SOL |
| Each allocation transfer | ~0.002 SOL |
| **Total mainnet** | **~0.6 SOL** |

---

## Useful Links

| Resource | URL |
|---|---|
| Solana CLI docs | https://docs.solana.com/cli |
| SPL Token docs | https://spl.solana.com/token |
| Solana Explorer (devnet) | https://explorer.solana.com?cluster=devnet |
| Solana Explorer (mainnet) | https://explorer.solana.com |
| Metaplex token metadata | https://developers.metaplex.com/token-metadata |
| Pinata IPFS | https://www.pinata.cloud |
| Jupiter listing | https://station.jup.ag/partners/token-list |
| Raydium pools | https://raydium.io/liquidity/create/ |
