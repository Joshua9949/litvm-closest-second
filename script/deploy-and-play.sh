#!/usr/bin/env bash
# Deploy ClosestSecondWins to LitVM LiteForge testnet (chain 4441) and play
# one full Duel round with throwaway wallets from .env. Testnet zkLTC only.
# Faucet first: https://faucet.testnet.liteforge.zeeve.net/ (0.05 zkLTC per
# wallet per 24h). Fund DEPLOYER, PLAYER_A and PLAYER_B.
set -euo pipefail
cd "$(dirname "$0")/.."
set -a; . ./.env; set +a
CAST="$HOME/workspace/.foundry/bin/cast"
FORGE="$HOME/workspace/.foundry/bin/forge"
RPC="${RPC_URL:-https://rpc.testnet.liteforge.zeeve.net/}"
EXPLORER="https://explorer.testnet.liteforge.zeeve.net"
EXPECTED_CHAIN="${EXPECTED_CHAIN:-4441}"

chain_id=$("$CAST" chain-id --rpc-url "$RPC")
[ "$chain_id" = "$EXPECTED_CHAIN" ] || { echo "Wrong chain: $chain_id"; exit 1; }
for a in "$DEPLOYER_ADDRESS" "$PLAYER_A_ADDRESS" "$PLAYER_B_ADDRESS"; do
  echo "$a balance wei: $("$CAST" balance "$a" --rpc-url "$RPC")"
done

"$FORGE" build >/dev/null
BYTECODE=$(python3 -c "import json;print(json.load(open('out/ClosestSecondWins.sol/ClosestSecondWins.json'))['bytecode']['object'])")

echo "== Deploy =="
DEPLOY_JSON=$("$CAST" send --rpc-url "$RPC" --private-key "$DEPLOYER_PRIVATE_KEY" \
  --gas-limit 3000000 --json --create "$BYTECODE")
echo "$DEPLOY_JSON" | python3 -m json.tool
CONTRACT=$(echo "$DEPLOY_JSON" | python3 -c "import json,sys;print(json.load(sys.stdin)['contractAddress'])")
DEPLOY_TX=$(echo "$DEPLOY_JSON" | python3 -c "import json,sys;print(json.load(sys.stdin)['transactionHash'])")
echo "CONTRACT=$CONTRACT"
echo "Explorer: $EXPLORER/address/$CONTRACT"

# Top up players with a little extra gas money beyond their faucet claim.
for a in "$PLAYER_A_ADDRESS" "$PLAYER_B_ADDRESS"; do
  echo "== Fund $a with 0.001 zkLTC gas top-up =="
  "$CAST" send "$a" --value 0.001ether --gas-limit 30000 \
    --rpc-url "$RPC" --private-key "$DEPLOYER_PRIVATE_KEY" --json \
    | python3 -c "import json,sys;d=json.load(sys.stdin);print('tx',d['transactionHash'],'status',d['status'])"
done

# Commitments, mirroring the OpenVM guest encoding (see README).
read -r SECRET_COMMIT COMMIT_A COMMIT_B SALT_SECRET SALT_A SALT_B <<EOF
$(python3 - <<'PY'
import hashlib
def salt(n): return n.to_bytes(32, "big")
def secret_commit(round_id, leg, target, s):
    eff = round_id | (leg << 32)
    return "0x" + hashlib.sha256(b"closest-second-wins/secret/v1" + eff.to_bytes(8,"little") + target.to_bytes(4,"little") + s).hexdigest()
def commit(round_id, leg, idx, guess, bid, s):
    eff = round_id | (leg << 32)
    return "0x" + hashlib.sha256(b"closest-second-wins/commitment/v1" + eff.to_bytes(8,"little") + idx.to_bytes(4,"little") + guess.to_bytes(4,"little") + bid.to_bytes(8,"little") + s).hexdigest()
ss, sa, sb = salt(111), salt(222), salt(333)
# Round id is nextRoundId on a fresh deploy = 1. Target 43200 (12:00:00),
# A guesses 43190 (10s off, wins), B guesses 43260 (60s off). Bids 0.01 each.
print(secret_commit(1,0,43200,ss), commit(1,0,0,43190,10**16,sa), commit(1,0,1,43260,10**16,sb),
      "0x"+ss.hex(), "0x"+sa.hex(), "0x"+sb.hex())
PY
)
EOF

send() { # key, description, args...
  local key="$1"; local desc="$2"; shift 2
  echo "== $desc =="
  "$CAST" send "$CONTRACT" "$@" --gas-limit 600000 \
    --rpc-url "$RPC" --private-key "$key" --json \
    | python3 -c "import json,sys;d=json.load(sys.stdin);print('tx',d['transactionHash'],'status',d['status'],'gasUsed',int(d['gasUsed'],16))"
}

send "$DEPLOYER_PRIVATE_KEY" "createRound duel" "createRound(bytes32,uint256,uint256,uint256)" "$SECRET_COMMIT" 2 3600 3600
send "$PLAYER_A_PRIVATE_KEY" "A joins 0.01" "join(uint256,bytes32)" 1 "$COMMIT_A" --value 0.01ether
send "$PLAYER_B_PRIVATE_KEY" "B joins 0.01" "join(uint256,bytes32)" 1 "$COMMIT_B" --value 0.01ether
send "$DEPLOYER_PRIVATE_KEY" "creator reveals secret" "revealSecret(uint256,uint32,bytes32)" 1 43200 "$SALT_SECRET"
send "$PLAYER_A_PRIVATE_KEY" "A reveals" "revealGuess(uint256,uint32,bytes32)" 1 43190 "$SALT_A"
send "$PLAYER_B_PRIVATE_KEY" "B reveals" "revealGuess(uint256,uint32,bytes32)" 1 43260 "$SALT_B"
send "$DEPLOYER_PRIVATE_KEY" "settle" "settle(uint256)" 1

echo "== Round state =="
"$CAST" call "$CONTRACT" "getRound(uint256)(address,uint8,uint256,uint256,uint256,uint256,uint256,bool,address)" 1 --rpc-url "$RPC"
echo "== networkInfo =="
"$CAST" call "$CONTRACT" "networkInfo()(uint256,uint256,uint256)" --rpc-url "$RPC"
echo "== Final balances wei =="
for a in "$DEPLOYER_ADDRESS" "$PLAYER_A_ADDRESS" "$PLAYER_B_ADDRESS" "$CONTRACT"; do
  echo "$a $("$CAST" balance "$a" --rpc-url "$RPC")"
done
echo "CONTRACT=$CONTRACT DEPLOY_TX=$DEPLOY_TX"
