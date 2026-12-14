# Chainlink CCIP Token Transfer

Assignment 20 | Solidity 0.8.24 | Foundry

## Objective
Send supported test tokens between chains via CCIP and trace message ID and destination balance.

## Project layout
- `src/Assignment.sol` — implementation
- `test/Assignment.t.sol` — local Foundry tests
- `script/Deploy.s.sol` — deployment entry point
- `setup.sh` — pinned library installation
- `.github/workflows/ci.yml` — build/test workflow

## Getting started
Install Foundry from https://getfoundry.sh/introduction/installation/ and Git. From this repository:

```bash
bash setup.sh
forge build
forge test -vvv
```

## Deploy
Start `anvil` in a separate terminal. Import a dedicated test-only signer with `cast wallet import test-deployer --interactive` (never commit keys). Set any variables documented below; use `cp .env.example .env`, edit, then `set -a; source .env; set +a`.

```bash
forge script script/Deploy.s.sol:Deploy --rpc-url http://127.0.0.1:8545 --account test-deployer --sender YOUR_SIGNER_ADDRESS --broadcast
```

Replace the RPC URL with a configured testnet URL for live testing. Fund the signer with test ETH. Do not use mainnet or real funds.

## Demonstration and design notes
Native fee, token-only delivery to a destination EOA (no receiver contract needed). The local router is deliberately a same-chain simulation and not Chainlink or a real bridge. It tests fee handling, message IDs and delivery accounting, not CCIP consensus or finality.

Live: select two supported testnets and a supported token/pool route from https://docs.chain.link/ccip/directory. Confirm the selected route supports this router ABI and GenericExtraArgsV2; newer versions may recommend a different extra-args codec. Set `LOCAL_MODE=false`, `ADMIN` (same as deploying signer), source `CCIP_ROUTER`, destination `DEST_SELECTOR` (CCIP selector, **not** EVM chain ID). Obtain the supported test token and native test ETH. Deploy, approve sender to spend source tokens, call `quote`, then `send` with the exact native fee (re-quote if changed). Use a small test amount and EOA receiver. Record the source transaction and `TokensSent` message ID, track at https://ccip.chain.link/, then read the destination token’s `balanceOf(recipient)` on the destination RPC. Actual testnet message ID and balances require a real funded transfer and are not fabricated. For custom tokens, separate pool and registry setup is necessary and not included. See https://docs.chain.link/ccip/evm/tutorials/application-developers/transfer-tokens-from-contract.

## Verification status
Educational starter project. Source and tests supplied; not independently compiled or executed in the generation environment. Run the commands above and record actual output before claiming passing tests or deployed addresses. Not audited or production-ready.
