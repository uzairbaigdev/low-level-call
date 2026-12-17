// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Receiver} from "./Receiver.sol";

/// @title Caller
/// @notice Demonstrates low-level calls to a Receiver and ETH forwarding.
contract Caller {
    address public immutable receiver;

    error InvalidTarget(address target);
    error LowLevelCallFailed(address target, bytes returnData);

    event EtherForwarded(address indexed target, address indexed sender, uint256 amount);

    constructor(address receiver_) {
        if (receiver_ == address(0) || receiver_.code.length == 0) {
            revert InvalidTarget(receiver_);
        }
        receiver = receiver_;
    }

    /// @notice Calls Receiver.setNumber using its ABI selector and decodes the result.
    function callSetNumber(uint256 newNumber) external returns (uint256 result) {
        return _callReceiver(abi.encodeWithSelector(Receiver.setNumber.selector, newNumber));
    }

    /// @notice Explicitly demonstrates abi.encodeWithSelector for Receiver.setNumber.
    function callSetNumberWithSelector(uint256 newNumber) external returns (uint256 result) {
        return _callReceiver(abi.encodeWithSelector(Receiver.setNumber.selector, newNumber));
    }

    /// @notice Executes encoded Receiver call data and decodes its uint256 return value.
    function _callReceiver(bytes memory callData) private returns (uint256 result) {
        (bool success, bytes memory returnData) = receiver.call(callData);
        if (!success) revert LowLevelCallFailed(receiver, returnData);

        result = abi.decode(returnData, (uint256));
    }

    /// @notice Calls Receiver.setNumber using its textual function signature.
    function callSetNumberWithSignature(uint256 newNumber) external returns (uint256 result) {
        (bool success, bytes memory returnData) =
            receiver.call(abi.encodeWithSignature("setNumber(uint256)", newNumber));
        if (!success) revert LowLevelCallFailed(receiver, returnData);

        result = abi.decode(returnData, (uint256));
    }

    /// @notice Forwards the caller-provided ETH to the Receiver using a low-level call.
    function sendEther() external payable {
        emit EtherForwarded(receiver, msg.sender, msg.value);

        (bool success, bytes memory returnData) = payable(receiver).call{value: msg.value}("");
        if (!success) revert LowLevelCallFailed(receiver, returnData);
    }
}
