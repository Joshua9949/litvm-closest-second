# LitVM Closest Second Wins — deployment state

Built by Joshua. Testnet only, $0 real money.

## Network

- LitVM LiteForge testnet, chain ID 4441, gas zkLTC
- RPC: https://rpc.testnet.liteforge.zeeve.net/
- Explorer: https://explorer.testnet.liteforge.zeeve.net
- Faucet: https://faucet.testnet.liteforge.zeeve.net/ (0.05 zkLTC/wallet/24h)

## Wallets (throwaway, keys in local .env chmod 600, never committed)

- Deployer/creator: 0xAa84fe016408776FF65591f0a948303185AB85C7
- Player A: 0xBF09197d6a0740c5fc7c4Fcd135c15F1bD95C839
- Player B: 0x8834Ce778A5EAA0Dfdd1faa9ab9693c85cEDbb23

Faucet claims 2026-12-22 (0.05 zkLTC each, all verified on-chain):
- Deployer tx 0xde1b1307ba3270b0a98b210ee85c062478cba012d89139c7009b928ed53c9180
- Player A tx 0x6424512a0588bb808c92b6938e47778188fff8fd4f44bfaa82f215f18db21391
- Player B tx 0x3fdc30dfab611bff134b3095ba54f61d3fee7fd83aa51ead9bd2d903d7f84c38

## Contract

- Address: 0x38f1f6665166d5b1119ee2d8fc10ca9adff9ae7f
- Explorer: https://explorer.testnet.liteforge.zeeve.net/address/0x38f1f6665166d5b1119ee2d8fc10ca9adff9ae7f
- Deploy tx: 0x50301adf81b2ef23f342d4ecb40eb67290640d890cc1584b410bda8b5b030054
- Source verified on Blockscout explorer: "Pass - Verified" (solc 0.8.19, Shanghai, optimizer 200)
- Local tests: forge 10/10

## Round 1 (Duel) — played 2026-12-22

Secret target 43200 (12:00:00). A guessed 43190 (10s off), B guessed
43260 (60s off). Both bid 0.01 zkLTC. A won the 0.02 zkLTC pot; contract
balance back to 0; phase Settled; winner Player A.

| Step | Tx |
|---|---|
| Gas top-up A (0.001) | 0x511f624b8b31acac4e24e03edf13f21fe9e33a5133eaf436c1c4726baf4a90ad |
| Gas top-up B (0.001) | 0xf3dfb91be987ae74bfbaf0566d1fbc8ed2f67acff738c75c8928886f3989c8d5 |
| createRound | 0x2c76c7f2447a8ce8582cab7cd0caffb9a6d0bcd1008fe8a7eaa84a8b783b3d77 |
| A joins 0.01 | 0x6b585db58a5ead0ecc71f8063e3ef87ef5f1737974c135b4370ec010088cbd49 |
| B joins 0.01 | 0x7b51f9748e62d76f6b832f8ac2631cb2fa5a5ffad262ea5cdbb7eaec95776e1f |
| Creator reveals secret | 0x7c6ec5afea2c0e8e61541a993a2adedab89a599e6555ea92f3e6a1b08901db94 |
| A reveals | 0xc3a11c16c22fa700b9e8efa902cfb01018b8f569d3d6ba570236da721bf2219f |
| B reveals | 0x39c68fbd73d6e3cbaf99f61c14464aed3f5e1effe3b9cc733b350a2ba3c492d6 |
| settle | 0x57776aed06a142b3b390c318dcac00b54e4d58699fc719dcfdefd2ba97ea46c1 |

All 10 txs (deploy + 9 above) status success. `networkInfo()` on the
deployed contract returned chain 4441 with the approximate Ethereum L1
block number, matching LitVM's documented Arbitrum EVM difference.

Final balances (wei): deployer 47979977530000000, A 60997821500000000,
B 40997832150000000, contract 0.

Note: first deploy attempt failed on a TLS connection drop to the RPC
before anything was sent (deployer nonce stayed 0); retry succeeded.
