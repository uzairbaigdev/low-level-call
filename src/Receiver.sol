// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title Receiver
/// @notice Receives ETH and exposes functions for low-level-call examples.
contract Receiver {
    address public immutable owner;
    uint256 public number;
    uint256 public totalReceived;
    address public lastSender;
    uint256 private _reentrancyStatus = 1;

    event EtherReceived(address indexed sender, uint256 amount);
    event NumberUpdated(address indexed caller, uint256 oldNumber, uint256 newNumber);
    event EtherWithdrawn(address indexed recipient, uint256 amount);

    error NotOwner();
    error InvalidRecipient();
    error InsufficientBalance();
    error EtherTransferFailed();
    error ReentrantCall();

    modifier nonReentrant() {
        if (_reentrancyStatus != 1) revert ReentrantCall();
        _reentrancyStatus = 2;
        _;
        _reentrancyStatus = 1;
    }

    constructor() {
        owner = msg.sender;
    }

    /// @notice Accepts ETH sent directly or through a low-level call.
    receive() external payable {
        totalReceived += msg.value;
        lastSender = msg.sender;
        emit EtherReceived(msg.sender, msg.value);
    }

    /// @notice Stores a number and returns the stored value to demonstrate return data.
    function setNumber(uint256 newNumber) external returns (uint256) {
        uint256 oldNumber = number;
        number = newNumber;
        lastSender = msg.sender;

        emit NumberUpdated(msg.sender, oldNumber, newNumber);
        return number;
    }

    /// @notice Withdraws ETH held by this contract to a chosen recipient.
    function withdraw(address payable recipient, uint256 amount) external nonReentrant {
        if (msg.sender != owner) revert NotOwner();
        if (recipient == address(0)) revert InvalidRecipient();
        if (amount > address(this).balance) revert InsufficientBalance();

        emit EtherWithdrawn(recipient, amount);

        // The nonReentrant modifier sets the lock before this external call.
        // forge-lint: disable-next-line(reentrancy-eth)
        (bool success,) = recipient.call{value: amount}("");
        if (!success) revert EtherTransferFailed();
    }
}
