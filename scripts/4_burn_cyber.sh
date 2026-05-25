#!/bin/bash
# ==============================================================
#  CyberInc — Manual Burn Script
#  Burns CYBER tokens from the reserve wallet permanently.
#  Reduces total supply — deflationary mechanism.
#
#  USAGE:
#    ./4_burn_cyber.sh <AMOUNT> devnet
#    ./4_burn_cyber.sh 1000000 mainnet-beta   # burn 1M CYBER
#
#  ⚠️  THIS IS IRREVERSIBLE — burned tokens are gone forever
# ==============================================================

set -e

AMOUNT="${1:-}"
NETWORK="${2:-devnet}"

if [ -z "$AMOUNT" ]; then
  echo "Usage: ./4_burn_cyber.sh <AMOUNT> [devnet|mainnet-beta]"
  echo "Example: ./4_burn_cyber.sh 1000000 devnet"
  exit 1
fi

MINT=$(cat ../cyber_mint_address.txt 2>/dev/null || echo "")
if [ -z "$MINT" ]; then
  echo "❌ No mint address. Run 1_deploy_cyber_token.sh first."
  exit 1
fi

solana config set --url "$NETWORK" --quiet

echo ""
echo "╔══════════════════════════════════════════╗"
echo "║   CyberInc — Token Burn                 ║"
echo "╚══════════════════════════════════════════╝"
echo ""
echo "  Mint    : $MINT"
echo "  Amount  : $AMOUNT CYBER"
echo "  Network : $NETWORK"
echo ""
echo "⚠️  WARNING: This is IRREVERSIBLE."
read -p "Type 'BURN' to confirm: " CONFIRM

if [ "$CONFIRM" != "BURN" ]; then
  echo "Burn cancelled."
  exit 0
fi

# Use reserve wallet as burn source
RESERVE_KEYPAIR="../wallets/reserve_wallet.json"
if [ ! -f "$RESERVE_KEYPAIR" ]; then
  echo "❌ Reserve wallet not found: $RESERVE_KEYPAIR"
  exit 1
fi

RESERVE_ADDR=$(solana-keygen pubkey "$RESERVE_KEYPAIR")

# Get reserve token account
TOKEN_ACCOUNT=$(spl-token accounts --owner "$RESERVE_ADDR" --output json \
  2>/dev/null | python3 -c "
import sys, json
data = json.load(sys.stdin)
for acc in data.get('accounts', []):
    if acc.get('mint') == '$MINT':
        print(acc['address'])
        break
" 2>/dev/null || echo "")

if [ -z "$TOKEN_ACCOUNT" ]; then
  echo "❌ No CYBER token account found for reserve wallet"
  exit 1
fi

BEFORE=$(spl-token supply "$MINT")
echo "Supply before burn: $BEFORE CYBER"

spl-token burn "$TOKEN_ACCOUNT" $AMOUNT \
  --owner "$RESERVE_KEYPAIR"

AFTER=$(spl-token supply "$MINT")
echo ""
echo "✅ Burn complete!"
echo "  Burned         : $AMOUNT CYBER"
echo "  Supply before  : $BEFORE"
echo "  Supply after   : $AFTER"
echo ""
echo "  Explorer: https://explorer.solana.com/address/$MINT?cluster=$NETWORK"

# Log the burn
echo "$(date) | Burned: $AMOUNT CYBER | Supply: $BEFORE → $AFTER | Network: $NETWORK" \
  >> ../burn_log.txt
echo "  Logged to: burn_log.txt"
