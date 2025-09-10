// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "forge-std/console.sol";
import "../src/SafeLock.sol";

contract SafeLockTest is Test {
    SafeLock safeLock;

    address internal user1 = address(0x111);
    address internal user2 = address(0x222);

    function setUp() public {
        safeLock = new SafeLock();
        // Fund the users for testing
        vm.deal(user1, 100 ether);
        vm.deal(user2, 100 ether);

        // Ensure the test addresses are treated as EOAs, not contracts
        // This prevents the "OutOfFunds" error on fallback/receive functions
        vm.etch(user1, bytes(""));
        vm.etch(user2, bytes(""));
    }

    function test_CreateLock() public {
        vm.prank(user1);
        safeLock.createLock{value: 10 ether}(10 ether, 5);
        (uint256 amt,) = safeLock.getLock(user1);
        assertEq(amt, 10 ether);
    }

    function test_EarlyWithdrawAll() public {
        uint256 initialBalance = 10 ether;

        vm.prank(user1);
        safeLock.createLock{value: initialBalance}(initialBalance, 10);

        uint256 balanceBeforeWithdrawal = user1.balance;
        vm.prank(user1);
        safeLock.earlyWithdrawAll();

        (uint256 amt,) = safeLock.getLock(user1);
        assertEq(amt, 0);

        uint256 penalty = (initialBalance * safeLock.PENALTY_PERCENT()) / 100;
        assertEq(user1.balance, balanceBeforeWithdrawal + initialBalance - penalty);
    }

    function test_PartialWithdrawAfterUnlock() public {
        uint256 initialLock = 10 ether;
        uint256 withdrawalAmount = 4 ether;

        vm.prank(user1);
        safeLock.createLock{value: initialLock}(initialLock, 1);

        // Increase time by 2 days
        vm.warp(block.timestamp + 2 days);

        uint256 balanceBeforeWithdrawal = user1.balance;
        vm.prank(user1);
        safeLock.withdraw(withdrawalAmount);

        (uint256 amt,) = safeLock.getLock(user1);
        assertEq(amt, 6 ether);

        uint256 reward = (withdrawalAmount * safeLock.REWARD_PERCENT()) / 100;
        assertEq(user1.balance, balanceBeforeWithdrawal + withdrawalAmount + reward);
    }

    function test_EarlyWithdrawWithPenalty() public {
        uint256 initialLock = 10 ether;
        uint256 withdrawalAmount = 4 ether;

        vm.prank(user1);
        safeLock.createLock{value: initialLock}(initialLock, 10);
        uint256 balanceBeforeWithdrawal = user1.balance;

        vm.prank(user1);
        safeLock.earlyWithdraw(withdrawalAmount);

        (uint256 amt,) = safeLock.getLock(user1);
        assertEq(amt, 6 ether);

        uint256 penalty = (withdrawalAmount * safeLock.PENALTY_PERCENT()) / 100;
        assertEq(user1.balance, balanceBeforeWithdrawal + withdrawalAmount - penalty);
    }

    function test_RevertWhenDoubleLock() public {
        vm.prank(user1);
        safeLock.createLock{value: 5 ether}(5 ether, 1);

        vm.prank(user1);
        vm.expectRevert(SafeLock.AlreadyHaveLock.selector);
        safeLock.createLock{value: 5 ether}(5 ether, 1);
    }

    function test_RevertWhenInvalidDuration() public {
        vm.prank(user1);
        vm.expectRevert(SafeLock.NotCorrectDuration.selector);
        safeLock.createLock{value: 1 ether}(1 ether, 0);
    }

    function test_RevertWhenWithdrawTooEarly() public {
        vm.prank(user1);
        safeLock.createLock{value: 5 ether}(5 ether, 10);

        vm.prank(user1);
        vm.expectRevert(SafeLock.LockNotExpired.selector);
        safeLock.withdrawAll();
    }
}
