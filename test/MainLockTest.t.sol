// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "forge-std/console.sol";
import "../src/MainVault.sol";

contract MainVaultTest is Test {
    MainVault mainVault;
    address internal safeLockAddress = address(0x111);
    address internal user1 = address(0x222);

    function setUp() public {
        mainVault = new MainVault();
        mainVault.setSafeLock(safeLockAddress);

        // Fund the safeLockAddress so it can send ETH to the vault.
        vm.deal(safeLockAddress, 100 ether);
        // Fund the user1 address for balance checks after withdrawals.
        vm.deal(user1, 100 ether);
    }

    function test_setSafeLock_succeeds() public {
        MainVault newVault = new MainVault();
        address testAddress = address(0x333);

        newVault.setSafeLock(testAddress);
        assertEq(newVault.safeLock(), testAddress);
    }

    function test_setSafeLock_revertsWhenCalledAgain() public {
        vm.expectRevert(MainVault.AlreadyInitialized.selector);
        mainVault.setSafeLock(address(0x444));
    }

    function test_depositFromSafeLock_succeeds() public {
        uint256 amount = 10 ether;
        vm.prank(safeLockAddress);
        mainVault.depositFromSafeLock{value: amount}(user1, amount);

        assertEq(mainVault.userBalances(user1), amount);
        assertEq(mainVault.totalDeposits(), amount);
    }

    function test_depositFromSafeLock_revertsWhenUnauthorized() public {
        uint256 amount = 10 ether;
        vm.expectRevert(MainVault.Unauthorized.selector);
        mainVault.depositFromSafeLock{value: amount}(user1, amount);
    }

    function test_release_early_succeeds() public {
        uint256 amount = 10 ether;

        // Deposit funds into the vault first
        vm.prank(safeLockAddress);
        mainVault.depositFromSafeLock{value: amount}(user1, amount);

        // Record balance before withdrawal
        uint256 userBalanceBefore = user1.balance;

        vm.prank(safeLockAddress);
        mainVault.release(user1, amount, true);

        assertEq(mainVault.userBalances(user1), 0);
        assertEq(user1.balance, userBalanceBefore + amount);
    }

    function test_release_revertsOnInsufficientBalance() public {
        uint256 amount = 10 ether;
        vm.prank(safeLockAddress);
        mainVault.depositFromSafeLock{value: amount}(user1, amount);

        vm.prank(safeLockAddress);
        vm.expectRevert(MainVault.InsufficientBalance.selector);
        mainVault.release(user1, amount + 1, false);
    }

    function test_collectPenalty_succeeds() public {
        uint256 initialDeposit = 10 ether;
        uint256 penaltyAmount = 1 ether;

        // Deposit funds into the vault first
        vm.prank(safeLockAddress);
        mainVault.depositFromSafeLock{value: initialDeposit}(user1, initialDeposit);

        vm.prank(safeLockAddress);
        mainVault.collectPenalty(user1, penaltyAmount);

        assertEq(mainVault.userBalances(user1), initialDeposit - penaltyAmount);
        assertEq(mainVault.totalPenalties(), penaltyAmount);
    }

    function test_collectPenalty_revertsOnInsufficientBalance() public {
        uint256 initialDeposit = 1 ether;
        uint256 penaltyAmount = 2 ether;

        // Deposit funds into the vault first
        vm.prank(safeLockAddress);
        mainVault.depositFromSafeLock{value: initialDeposit}(user1, initialDeposit);

        vm.prank(safeLockAddress);
        vm.expectRevert(MainVault.InsufficientBalance.selector);
        mainVault.collectPenalty(user1, penaltyAmount);
    }
}
