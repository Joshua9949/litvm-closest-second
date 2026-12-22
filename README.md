# Closest Second Wins — LitVM LiteForge Edition

Built by Joshua.

Closest Second Wins on LitVM's LiteForge testnet: players bid testnet
zkLTC and commit to a guessed second of the day, the creator commits to
the secret target second, everyone reveals, and the closest guess wins
the whole pot.

## Rules

- Each player chooses their own bid, minimum **0.01 zkLTC** (testnet).
- **Duel** = 2 players. **Open** = up to 20 players (creator sets the cap).
- Closest guess to the secret target second wins the **whole pot**.
- **Tie** = tied players face off in a tie-breaker leg: same pot, new
  secret, no new bid.
- Guesses are commit–reveal (LitVM state is public), so nobody can copy
  or react to another player's guess, and the creator cannot move the
  target after seeing the guesses.

## Commitment format (shared with the OpenVM proof)

Player commitments use the exact encoding of the OpenVM winner-proof guest
in [openvm-closest-second-proof](https://github.com/Joshua9949/openvm-closest-second-proof),
so a finished round's commitments can be fed straight into that guest to
prove the winner was picked correctly without revealing losing guesses:

```
sha256("closest-second-wins/commitment/v1"
       || round_id:u64le || player_index:u32le || guess:u32le
       || bid_wei:u64le || salt:bytes32)
```

Tie-breaker legs use `effective_round_id = round_id | (leg << 32)` in the
same encoding (the guest takes `round_id` as an arbitrary `u64`), which
also stops leg-0 commitments being replayed in a later leg. The creator's
secret commitment is
`sha256("closest-second-wins/secret/v1" || effective_round_id:u64le || target:u32le || salt:bytes32)`.
The contract exposes `computeCommitment` / `computeSecretCommitment`
helpers, and a test pins the encoding to an independently computed vector.

## Liveness / refunds

- Secret never revealed, or nobody reveals a guess → after the reveal
  deadline anyone can call `settle` and every bid is refunded.
- A player who does not reveal while others do forfeits their bid to the
  pot — revealing is the dominant move.
- Tie-breaker never started → after its deadline anyone can call
  `refundStalledTie` and every original bid is refunded.
- Known simplification: the commitment binds the join-order player index,
  so joining in the same block as another player can shift your index and
  break your reveal. Check your index in the `PlayerJoined` event. A
  production version would bind the player address instead.

## LitVM notes

- Built with Solidity 0.8.19 / Shanghai EVM, matching the
  [LitVM Foundry guide](https://docs.litvm.com/deploy-on-testnet/foundry.md).
- `networkInfo()` returns chain id, block number and timestamp. Per
  LitVM's documented Arbitrum EVM difference, `block.number` is the
  approximate Ethereum L1 block number, not the LitVM block number — so
  rounds are scheduled by `block.timestamp`, never by block number.

## Network (official docs, checked 2026-12-22)

- Chain ID `4441`, gas token `zkLTC` (testnet)
- RPC: `https://rpc.testnet.liteforge.zeeve.net/`
- Explorer: `https://explorer.testnet.liteforge.zeeve.net`
- Faucet: `https://faucet.testnet.liteforge.zeeve.net/`
- Testnet hub: `https://testnet.litvm.com`

Source: [Network Configuration](https://docs.litvm.com/get-started-on-testnet/network-configuration.md).
LiteForge infrastructure migrated from Caldera to Zeeve; chain id and gas
token are unchanged. Testnet zkLTC has no monetary value and is separate
from native LTC interoperability.

## Run it

```bash
forge test                      # 10 tests: duel, open, tie->tie-breaker,
                                # low bid, bad reveal, timeout refund,
                                # forfeit, stalled tie, network info, vector
bash script/deploy-and-play.sh  # deploy + one full Duel round on LiteForge
                                # (needs .env throwaway wallets, faucet-funded)
```

## Live deployment (2026-12-22)

Deployed and played on LitVM LiteForge testnet (chain 4441), source
verified on the explorer:

- Contract: [`0x38f1f6665166d5b1119ee2d8fc10ca9adff9ae7f`](https://explorer.testnet.liteforge.zeeve.net/address/0x38f1f6665166d5b1119ee2d8fc10ca9adff9ae7f)
- Deploy tx: `0x50301adf81b2ef23f342d4ecb40eb67290640d890cc1584b410bda8b5b030054`
- One full Duel round played (round 1): both players bid 0.01 zkLTC,
  guesses 43190 vs 43260 against secret 43200, closest (43190) won the
  0.02 zkLTC pot. Settle tx:
  `0x57776aed06a142b3b390c318dcac00b54e4d58699fc719dcfdefd2ba97ea46c1`
- `networkInfo()` on the deployed contract returned chain 4441 with the
  approximate Ethereum L1 block number, matching LitVM's documented
  Arbitrum EVM difference.
- Full tx list and balances: [STATE.md](STATE.md). Testnet can change or
  reset, so this deployment may disappear.

## Honest limits

- **Testnet only.** LiteForge is a test network; testnet zkLTC has no
  value, and the network can change or reset. Never send real funds to
  these addresses or this contract.
- Throwaway wallets only; keys live in a local `.env` (chmod 600), never
  committed.
- No on-chain OpenVM verifier yet: the guest proof is generated and
  verified off-chain (see the proof repo).
