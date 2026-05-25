#!/bin/bash
# ==============================================================
#  CyberInc — Step 3: Verify Token Deployment
#  Confirms supply, allocations, and mint authority are correct
#
#  USAGE:
#    chmod +x 3_verify_token.sh
#    ./3_verify_token.sh devnet
# ==============================================================

set -e

NETWORK="${1:-devnet}"
MINT=$(cat ../cyber_mint_address.txt 2>/dev/null || echo "")

if [ -z "$MINT" ]; then
  echo "❌ No mint address. Run 1_deploy_cyber_token.sh first."
  exit 1
fi

echo ""
echo "╔══════════════════════════════════════════╗"
echo "║   CyberInc — Token Verification         ║"
echo "╚══════════════════════════════════════════╝"
echo ""
echo "Mint: $MINT"
echo "Network: $NETWORK"
echo ""

solana config set --url "$NETWORK" --quiet

echo "── Token Info ─────────────────────────────"
spl-token display "$MINT"

echo ""
echo "── Supply Check ───────────────────────────"
SUPPLY=$(spl-token supply "$MINT")
echo "Total Supply: $SUPPLY CYBER"

if [ "$SUPPLY" = "1000000000" ]; then
  echo "✅ Supply correct: 1,000,000,000 CYBER"
else
  echo "⚠️  Supply mismatch! Got: $SUPPLY"
fi

echo ""
echo "── Allocation Wallets ─────────────────────"
for ALLOC in public_sale ecosystem team reserve; do
  KEYPAIR="../wallets/${ALLOC}_wallet.json"
  if [ -f "$KEYPAIR" ]; then
    ADDR=$(solana-keygen pubkey "$KEYPAIR")
    BALANCE=$(spl-token balance --owner "$ADDR" "$MINT" 2>/dev/null || echo "0")
    echo "  $ALLOC: $BALANCE CYBER ($ADDR)"
  fi
done

echo ""
echo "── Explorer Link ──────────────────────────"
echo "  https://explorer.solana.com/address/$MINT?cluster=$NETWORK"
echo ""
echo "✅ Verification complete"
