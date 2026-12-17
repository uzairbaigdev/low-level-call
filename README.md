# Low-Level Calls in Solidity

A Foundry project demonstrating how a Caller contract interacts with a Receiver using Solidity's low-level `call()`. It covers ABI function encoding, ETH forwarding, return-data decoding, failure handling, and reentrancy protection on the Receiver's withdrawal function.

## Build and test

```shell
forge build
forge test
forge lint src/Caller.sol src/Receiver.sol
```

## Deploy locally with Anvil

Start a local blockchain in one terminal:

```shell
anvil
```

In a second terminal, deploy both contracts using one of Anvil's printed development private keys:

```shell
forge script script/DeployLowLevelCall.s.sol:DeployLowLevelCallScript --rpc-url http://127.0.0.1:8545 --private-key <ANVIL_PRIVATE_KEY> --broadcast
```

The script deploys `Receiver` first, then deploys `Caller` with the Receiver's address. Forge prints the deployed addresses and writes transaction records under `broadcast/DeployLowLevelCall.s.sol/31337/`.

## Interact with the contracts

Replace the placeholders with the addresses printed by the deployment command. Update the Receiver's number through Caller using ABI signature encoding:

```shell
cast send <CALLER_ADDRESS> "callSetNumberWithSignature(uint256)" 123 --rpc-url http://127.0.0.1:8545 --private-key <ANVIL_PRIVATE_KEY>
```

Read the number directly from Receiver:

```shell
cast call <RECEIVER_ADDRESS> "number()(uint256)" --rpc-url http://127.0.0.1:8545
```

Forward ETH through Caller to Receiver:

```shell
cast send <CALLER_ADDRESS> "sendEther()" --value 0.1ether --rpc-url http://127.0.0.1:8545 --private-key <ANVIL_PRIVATE_KEY>
```

Use Anvil's development keys only on the local chain. For a public network, use a trusted RPC endpoint and secure a funded deployment account; never commit private keys.
