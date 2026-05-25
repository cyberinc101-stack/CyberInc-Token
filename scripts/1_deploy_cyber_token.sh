#!/bin/bash
# ==============================================================
#  CyberInc — CYBER SPL Token Deployment
#  Step 1: Deploy the token to Solana devnet or mainnet
#
#  USAGE:
#    chmod +x 1_deploy_cyber_token.sh
#    ./1_deploy_cyber_token.sh devnet       # test first
#    ./1_deploy_cyber_token.sh mainnet-beta # real deployment
#
#  REQUIREMENTS (see README.md for install links):
#    - Solana CLI
#    - spl-token CLI
# ==============================================================

set -e

NETWORK="${1:-devnet}"
TOKEN_NAME="CyberInc"
TOKEN_SYMBOL="CYBER"
DECIMALS=9
TOTAL_SUPPLY=1000000000   # 1,000,000,000 CYBER

# Allocations
PUBLIC_SALE=400000000     # 40%
ECOSYSTEM=300000000       # 30%
TEAM=200000000            # 20%
RESERVE=100000000         # 10%

DEPLOYER_KEYPAIR="$HOME/.config/solana/cyberinc-deployer.json"
OUTPUT_FILE="../cyber_token_info.txt"

echo ""
echo "╔══════════════════════════════════════════╗"
echo "║   CyberInc (CYBER) — Token Deployment    ║"
echo "║   Network : $NETWORK"
echo "║   Supply  : 1,000,000,000 CYBER          ║"
echo "╚══════════════════════════════════════════╝"
echo ""

# ── Step 1: Check tools ───────────────────────────────────────
echo "[1/9] Checking required tools..."
command -v solana   >/dev/null || { echo "❌ solana CLI not found. See README.md"; exit 1; }
command -v spl-token >/dev/null || { echo "❌ spl-token not found. See README.md"; exit 1; }
echo "✅ All tools found"

# ── Step 2: Set network ───────────────────────────────────────
echo ""
echo "[2/9] Setting network: $NETWORK"
solana config set --url "$NETWORK" --quiet
echo "✅ Network set"

# ── Step 3: Deployer keypair ──────────────────────────────────
echo ""
echo "[3/9] Loading deployer wallet..."
if [ ! -f "$DEPLOYER_KEYPAIR" ]; then
  echo "No keypair found — generating new deployer wallet..."
  solana-keygen new --outfile "$DEPLOYER_KEYPAIR" --no-bip39-passphrase --silent
  echo "⚠️  BACK UP THIS FILE: $DEPLOYER_KEYPAIR"
fi
solana config set --keypair "$DEPLOYER_KEYPAIR" --quiet
DEPLOYER=$(solana address)
echo "✅ Deployer: $DEPLOYER"

# ── Step 4: Fund wallet ───────────────────────────────────────
echo ""
echo "[4/9] Checking SOL balance..."
if [ "$NETWORK" = "devnet" ]; then
  echo "Devnet — requesting airdrop of 2 SOL..."
  solana airdrop 2 --quiet 2>/dev/null || echo "Airdrop skipped (may already have SOL)"
fi
BALANCE=$(solana balance | awk '{print $1}')
echo "✅ Balance: $BALANCE SOL"
if (( $(echo "$BALANCE < 0.5" | bc -l) )); then
  echo "❌ Need at least 0.5 SOL to deploy. Fund wallet: $DEPLOYER"
  exit 1
fi

# ── Step 5: Create mint ───────────────────────────────────────
echo ""
echo "[5/9] Creating CYBER token mint..."
MINT=$(spl-token create-token \
  --decimals $DECIMALS \
  2>&1 | grep "Address:" | awk '{print $2}')
echo "✅ Mint address: $MINT"
echo "$MINT" > ../cyber_mint_address.txt

# ── Step 6: Create deployer token account ────────────────────
echo ""
echo "[6/9] Creating deployer token account..."
DEPLOYER_TOKEN_ACCOUNT=$(spl-token create-account "$MINT" \
  2>&1 | grep "Creating account" | awk '{print $3}')
echo "✅ Token account: $DEPLOYER_TOKEN_ACCOUNT"

# ── Step 7: Mint full supply ──────────────────────────────────
echo ""
echo "[7/9] Minting 1,000,000,000 CYBER..."
spl-token mint "$MINT" $TOTAL_SUPPLY "$DEPLOYER_TOKEN_ACCOUNT" --quiet
echo "✅ Full supply minted to deployer"

# ── Step 8: Create allocation wallets & distribute ───────────
echo ""
echo "[8/9] Creating allocation wallets and distributing..."
mkdir -p ../wallets

declare -A ALLOC_AMOUNTS
ALLOC_AMOUNTS[public_sale]=$PUBLIC_SALE
ALLOC_AMOUNTS[ecosystem]=$ECOSYSTEM
ALLOC_AMOUNTS[team]=$TEAM
ALLOC_AMOUNTS[reserve]=$RESERVE

declare -A ALLOC_LABELS
ALLOC_LABELS[public_sale]="Public Sale (40%)"
ALLOC_LABELS[ecosystem]="Ecosystem   (30%)"
ALLOC_LABELS[team]="Team        (20%)"
ALLOC_LABELS[reserve]="Reserve     (10%)"

for ALLOC in public_sale ecosystem team reserve; do
  KEYPAIR_PATH="../wallets/${ALLOC}_wallet.json"
  if [ ! -f "$KEYPAIR_PATH" ]; then
    solana-keygen new --outfile "$KEYPAIR_PATH" --no-bip39-passphrase --silent
  fi
  ALLOC_ADDR=$(solana-keygen pubkey "$KEYPAIR_PATH")
  AMOUNT=${ALLOC_AMOUNTS[$ALLOC]}
  LABEL=${ALLOC_LABELS[$ALLOC]}

  spl-token transfer "$MINT" $AMOUNT "$ALLOC_ADDR" \
    --fund-recipient --allow-unfunded-recipient --quiet

  echo "  ✅ ${LABEL}: $AMOUNT CYBER → $ALLOC_ADDR"
done

# ── Step 9: Disable mint (fixed supply forever) ───────────────
echo ""
echo "[9/9] Disabling mint authority — supply locked forever..."
spl-token authorize "$MINT" mint --disable --quiet
echo "✅ Mint authority disabled. Supply is permanently fixed."

# ── Save summary ──────────────────────────────────────────────
cat > "$OUTPUT_FILE" << EOF
======================================
  CyberInc (CYBER) Token Info
======================================
Token Name   : CyberInc
Symbol       : CYBER
Mint Address : $MINT
Network      : $NETWORK
Total Supply : 1,000,000,000
Decimals     : $DECIMALS
Mint Auth    : DISABLED (fixed supply)
Deployer     : $DEPLOYER

Allocations:
  Public Sale (40%) : $(solana-keygen pubkey ../wallets/public_sale_wallet.json)
  Ecosystem   (30%) : $(solana-keygen pubkey ../wallets/ecosystem_wallet.json)
  Team        (20%) : $(solana-keygen pubkey ../wallets/team_wallet.json)
  Reserve     (10%) : $(solana-keygen pubkey ../wallets/reserve_wallet.json)

Explorer:
  https://explorer.solana.com/address/$MINT?cluster=$NETWORK

Next Steps:
  1. Run 2_add_metadata.sh to add name/logo
  2. Run 3_verify_token.sh to confirm everything
  3. Submit to Jupiter: https://station.jup.ag/partners/token-list
  4. Submit to Raydium for liquidity pool
======================================
EOF

echo ""
echo "╔══════════════════════════════════════════╗"
echo "║        ✅ DEPLOYMENT COMPLETE!           ║"
echo "╚══════════════════════════════════════════╝"
echo ""
echo "  Mint Address : $MINT"
echo "  Explorer     : https://explorer.solana.com/address/$MINT?cluster=$NETWORK"
echo ""
echo "  Full details saved to: cyber_token_info.txt"
echo "  Next: run ./scripts/2_add_metadata.sh"
echo ""
