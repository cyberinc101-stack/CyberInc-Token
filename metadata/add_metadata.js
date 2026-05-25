// ==============================================================
//  CyberInc — Attach On-Chain Metadata (Metaplex)
//  Adds token name, symbol, and logo URI to CYBER on Solana
//
//  USAGE:
//    node add_metadata.js <MINT_ADDRESS> <NETWORK>
//
//  BEFORE RUNNING:
//    1. Upload cyber_logo.png to IPFS or Arweave
//    2. Upload cyber_metadata.json to IPFS or Arweave
//    3. Paste the metadata JSON URI below as METADATA_URI
// ==============================================================

const { createUmi } = require("@metaplex-foundation/umi-bundle-defaults");
const {
  createMetadataAccountV3,
  mplTokenMetadata,
} = require("@metaplex-foundation/mpl-token-metadata");
const {
  keypairIdentity,
  publicKey,
} = require("@metaplex-foundation/umi");
const { Connection, Keypair } = require("@solana/web3.js");
const fs = require("fs");
const path = require("path");

// ── Config — update METADATA_URI after uploading to IPFS ────
const TOKEN_NAME    = "CyberInc";
const TOKEN_SYMBOL  = "CYBER";

// After you upload cyber_metadata.json to IPFS/Arweave,
// paste the URI here. Example (Arweave):
// "https://arweave.net/YOUR_TX_ID"
// Example (IPFS):
// "https://ipfs.io/ipfs/YOUR_CID/cyber_metadata.json"
const METADATA_URI  = "https://YOUR_IPFS_OR_ARWEAVE_URI_HERE";

// ── Main ──────────────────────────────────────────────────────
async function addMetadata() {
  const mintAddress = process.argv[2];
  const network     = process.argv[3] || "devnet";

  if (!mintAddress) {
    console.error("Usage: node add_metadata.js <MINT_ADDRESS> [devnet|mainnet-beta]");
    process.exit(1);
  }

  if (METADATA_URI.includes("YOUR_IPFS")) {
    console.error("❌ Update METADATA_URI in add_metadata.js before running.");
    console.error("   Upload cyber_metadata.json to IPFS or Arweave first.");
    process.exit(1);
  }

  const rpcUrl = network === "mainnet-beta"
    ? "https://api.mainnet-beta.solana.com"
    : "https://api.devnet.solana.com";

  console.log(`\nAttaching metadata to: ${mintAddress}`);
  console.log(`Network: ${network}`);
  console.log(`Metadata URI: ${METADATA_URI}\n`);

  // Load deployer keypair
  const keypairPath = path.join(
    process.env.HOME,
    ".config/solana/cyberinc-deployer.json"
  );
  if (!fs.existsSync(keypairPath)) {
    console.error(`❌ Deployer keypair not found: ${keypairPath}`);
    process.exit(1);
  }

  const keypairData = JSON.parse(fs.readFileSync(keypairPath, "utf8"));
  const solanaKeypair = Keypair.fromSecretKey(new Uint8Array(keypairData));

  // Setup UMI
  const umi = createUmi(rpcUrl).use(mplTokenMetadata());
  const umiKeypair = {
    publicKey: publicKey(solanaKeypair.publicKey.toBase58()),
    secretKey: solanaKeypair.secretKey,
  };
  umi.use(keypairIdentity(umiKeypair));

  // Create metadata account
  const mint = publicKey(mintAddress);

  const tx = await createMetadataAccountV3(umi, {
    mint,
    mintAuthority: umiKeypair,
    payer: umiKeypair,
    updateAuthority: umiKeypair.publicKey,
    data: {
      name: TOKEN_NAME,
      symbol: TOKEN_SYMBOL,
      uri: METADATA_URI,
      sellerFeeBasisPoints: 0,
      creators: null,
      collection: null,
      uses: null,
    },
    isMutable: true,
    collectionDetails: null,
  }).sendAndConfirm(umi);

  console.log("✅ Metadata attached successfully!");
  console.log(`   Token Name   : ${TOKEN_NAME}`);
  console.log(`   Symbol       : ${TOKEN_SYMBOL}`);
  console.log(`   Metadata URI : ${METADATA_URI}`);
  console.log(`\n   View on Explorer:`);
  console.log(`   https://explorer.solana.com/address/${mintAddress}?cluster=${network}`);
}

addMetadata().catch((err) => {
  console.error("❌ Error:", err.message || err);
  process.exit(1);
});
