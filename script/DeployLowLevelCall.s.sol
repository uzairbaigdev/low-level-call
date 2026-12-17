// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script} from "forge-std/Script.sol";
import {Caller} from "../src/Caller.sol";
import {Receiver} from "../src/Receiver.sol";

/// @notice Deploys Receiver and its associated Caller contract.
contract DeployLowLevelCallScript is Script {
    function run() external returns (Receiver receiver, Caller caller) {
        vm.startBroadcast();
        receiver = new Receiver();
        caller = new Caller(address(receiver));
        vm.stopBroadcast();
    }
}
