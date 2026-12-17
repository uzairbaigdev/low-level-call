// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {Caller} from "../src/Caller.sol";
import {Receiver} from "../src/Receiver.sol";

contract RevertingTarget {
    error CallRejected();

    fallback() external payable {
        revert CallRejected();
    }
}

contract ReentrantOwner {
    Receiver public immutable receiver;
    bool public reentryBlocked;

    constructor() {
        receiver = new Receiver();
    }

    function withdraw(uint256 amount) external {
        receiver.withdraw(payable(address(this)), amount);
    }

    receive() external payable {
        try receiver.withdraw(payable(address(this)), msg.value) {}
        catch {
            reentryBlocked = true;
        }
    }
}

contract LowLevelCallTest is Test {
    Caller private caller;
    Receiver private receiver;
    address private user = makeAddr("user");

    function setUp() public {
        receiver = new Receiver();
        caller = new Caller(address(receiver));
        vm.deal(user, 10 ether);
    }

    function testCallWithSelectorUpdatesReceiverAndDecodesResult() public {
        uint256 returnedNumber = caller.callSetNumberWithSelector(42);

        assertEq(returnedNumber, 42);
        assertEq(receiver.number(), 42);
        assertEq(receiver.lastSender(), address(caller));
    }

    function testCallWithSignatureUpdatesReceiverAndDecodesResult() public {
        uint256 returnedNumber = caller.callSetNumberWithSignature(99);

        assertEq(returnedNumber, 99);
        assertEq(receiver.number(), 99);
    }

    function testSendEtherForwardsValueAndReceiverTracksIt() public {
        vm.prank(user);
        caller.sendEther{value: 1 ether}();

        assertEq(address(receiver).balance, 1 ether);
        assertEq(receiver.totalReceived(), 1 ether);
        assertEq(receiver.lastSender(), address(caller));
    }

    function testRevertDataIsReturnedWhenFunctionCallFails() public {
        RevertingTarget target = new RevertingTarget();
        Caller failingCaller = new Caller(address(target));
        bytes memory targetError = abi.encodeWithSelector(RevertingTarget.CallRejected.selector);

        vm.expectRevert(abi.encodeWithSelector(Caller.LowLevelCallFailed.selector, address(target), targetError));
        failingCaller.callSetNumber(1);
    }

    function testEtherTransferFailureRevertsAndPreservesFunds() public {
        RevertingTarget target = new RevertingTarget();
        Caller failingCaller = new Caller(address(target));
        vm.deal(address(this), 1 ether);
        bytes memory targetError = abi.encodeWithSelector(RevertingTarget.CallRejected.selector);

        vm.expectRevert(abi.encodeWithSelector(Caller.LowLevelCallFailed.selector, address(target), targetError));
        failingCaller.sendEther{value: 1 ether}();

        assertEq(address(failingCaller).balance, 0);
        assertEq(address(target).balance, 0);
    }

    function testCallerRejectsNonContractReceiver() public {
        address nonContract = makeAddr("nonContract");

        vm.expectRevert(abi.encodeWithSelector(Caller.InvalidTarget.selector, nonContract));
        new Caller(nonContract);
    }

    function testReceiverOwnerCanWithdrawReceivedEther() public {
        vm.prank(user);
        caller.sendEther{value: 1 ether}();
        uint256 balanceBefore = user.balance;

        receiver.withdraw(payable(user), 0.4 ether);

        assertEq(user.balance, balanceBefore + 0.4 ether);
        assertEq(address(receiver).balance, 0.6 ether);
    }

    function testOnlyReceiverOwnerCanWithdraw() public {
        vm.prank(user);
        vm.expectRevert(Receiver.NotOwner.selector);
        receiver.withdraw(payable(user), 0);
    }

    function testReentrancyGuardBlocksWithdrawalReentry() public {
        ReentrantOwner maliciousOwner = new ReentrantOwner();
        vm.deal(address(maliciousOwner.receiver()), 1 ether);

        maliciousOwner.withdraw(1 ether);

        assertTrue(maliciousOwner.reentryBlocked());
        assertEq(address(maliciousOwner.receiver()).balance, 0);
        assertEq(address(maliciousOwner).balance, 1 ether);
    }
}
