#!/bin/bash
# ==============================================================
#  CyberInc — Step 2: Add Token Metadata
#  Attaches name, symbol, logo to your CYBER token on-chain
#  using the Metaplex Token Metadata standard.
#
#  USAGE:
#    chmod +x 2_add_metadata.sh
#    ./2_add_metadata.sh devnet
#    ./2_add_metadata.sh mainnet-beta
#
#  REQUIREMENTS:
#    - Node.js 18+ (https://nodejs.org)
#    - npm
# ==============================================================

set -e

NETWORK="${1:-devnet}"
MINT_FILE="../cyber_mint_address.txt"

if [ ! -f "$MINT_FILE" ]; then
  echo "❌ No mint address found. Run 1_deploy_cyber_token.sh first."
  exit 1
fi

MINT=$(cat "$MINT_FILE")
echo ""
echo "Adding metadata for mint: $MINT"
echo "Network: $NETWORK"
echo ""

# ── Install Node deps if needed ───────────────────────────────
echo "Installing Node.js dependencies..."
cd ../metadata
npm install --silent
echo "✅ Dependencies installed"

# ── Run metadata upload ───────────────────────────────────────
echo ""
echo "Attaching on-chain metadata..."
node add_metadata.js "$MINT" "$NETWORK"
