// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./MainVault.sol";

contract SafeLock {
    struct LockInfo {
        uint256 amount;
        uint64 unlockTime;
    }

    mapping(address => LockInfo) public locks;
    mapping(address => bool) public haveALock;

    MainVault public mainVault;

    uint256 public constant MAX_LOCK_DURATION = 365 days;
    uint256 public constant MIN_LOCK_DURATION = 1 days;
    uint16 public constant PENALTY_PERCENT = 5;
    uint16 public constant REWARD_PERCENT = 5;

    error NotCorrectDuration();
    error AlreadyHaveLock();
    error NoActiveLock();
    error LockNotExpired();
    error InsufficientBalance();

    modifier onlyWithLock() {
        if (!haveALock[msg.sender]) revert NoActiveLock();
        _;
    }

    modifier noActiveLocks() {
        if (haveALock[msg.sender]) revert AlreadyHaveLock();
        _;
    }

    constructor() {
        mainVault = new MainVault();
        mainVault.setSafeLock(address(this));
    }

    function createLock(uint256 _amount, uint64 _lockDays) external payable noActiveLocks {
        uint64 duration = _lockDays * 1 days;
        if (duration > MAX_LOCK_DURATION || duration < MIN_LOCK_DURATION) revert NotCorrectDuration();
        if (msg.value != _amount) revert InsufficientBalance();

        locks[msg.sender] = LockInfo({amount: _amount, unlockTime: uint64(block.timestamp + duration)});
        haveALock[msg.sender] = true;

        mainVault.depositFromSafeLock{value: msg.value}(msg.sender, _amount);
    }

    function withdrawAll() external onlyWithLock {
        LockInfo storage userLock = locks[msg.sender];
        if (block.timestamp < userLock.unlockTime) revert LockNotExpired();

        uint256 amount = userLock.amount;
        delete locks[msg.sender];
        haveALock[msg.sender] = false;

        mainVault.release(msg.sender, amount, false);
    }

    function withdraw(uint256 _amount) external onlyWithLock {
        LockInfo storage userLock = locks[msg.sender];
        if (block.timestamp < userLock.unlockTime) revert LockNotExpired();
        if (_amount == 0 || _amount > userLock.amount) revert InsufficientBalance();

        userLock.amount -= _amount;
        if (userLock.amount == 0) {
            delete locks[msg.sender];
            haveALock[msg.sender] = false;
        }

        mainVault.release(msg.sender, _amount, false);
    }

    function earlyWithdrawAll() external onlyWithLock {
        LockInfo storage userLock = locks[msg.sender];
        uint256 total = userLock.amount;
        uint256 penalty = (total * PENALTY_PERCENT) / 100;
        uint256 payout = total - penalty;

        delete locks[msg.sender];
        haveALock[msg.sender] = false;

        mainVault.collectPenalty(msg.sender, penalty);
        mainVault.release(msg.sender, payout, true);
    }

    function earlyWithdraw(uint256 _amount) external onlyWithLock {
        LockInfo storage userLock = locks[msg.sender];
        if (_amount == 0 || _amount > userLock.amount) revert InsufficientBalance();

        uint256 penalty = (_amount * PENALTY_PERCENT) / 100;
        uint256 payout = _amount - penalty;

        userLock.amount -= _amount;
        if (userLock.amount == 0) {
            delete locks[msg.sender];
            haveALock[msg.sender] = false;
        }

        mainVault.collectPenalty(msg.sender, penalty);
        mainVault.release(msg.sender, payout, true);
    }

    function getLock(address user) external view returns (uint256, uint64) {
        LockInfo memory info = locks[user];
        return (info.amount, info.unlockTime);
    }
}
