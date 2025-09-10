// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract MainVault {
    address public safeLock;
    uint16 public constant REWARD_PERCENT = 5;

    mapping(address => uint256) public userBalances;
    uint256 public totalDeposits;
    uint256 public totalPenalties;

    error Unauthorized();
    error TransferFailed();
    error AlreadyInitialized();
    error InsufficientBalance();

    event SafeLockSet(address safeLock);
    event Deposited(address indexed user, uint256 amount);
    event PenaltyCollected(address indexed user, uint256 penaltyAmount);
    event Released(address indexed user, uint256 amount);
    event RewardPaid(address indexed user, uint256 reward);

    modifier onlySafeLock() {
        if (msg.sender != safeLock) revert Unauthorized();
        _;
    }

    constructor() {}

    function setSafeLock(address _safeLock) external {
        if (safeLock != address(0)) revert AlreadyInitialized();
        safeLock = _safeLock;
        emit SafeLockSet(_safeLock);
    }

    function depositFromSafeLock(address user, uint256 amount) external payable onlySafeLock {
        require(msg.value == amount, "Incorrect ETH sent");
        userBalances[user] += amount;
        totalDeposits += amount;
        emit Deposited(user, amount);
    }

    function collectPenalty(address user, uint256 penaltyAmount) external onlySafeLock {
        if (userBalances[user] < penaltyAmount) revert InsufficientBalance();
        userBalances[user] -= penaltyAmount;
        totalPenalties += penaltyAmount;
        emit PenaltyCollected(user, penaltyAmount);
    }

    /// @param isEarly true if early withdraw (no reward), false if normal unlock
    function release(address user, uint256 amount, bool isEarly) external onlySafeLock {
        if (userBalances[user] < amount) revert InsufficientBalance();

        uint256 totalPayout = amount;

        // Effects: Update state before external calls
        userBalances[user] -= amount;
        totalDeposits -= amount;

        if (!isEarly) {
            uint256 reward = (amount * REWARD_PERCENT) / 100;
            totalDeposits += reward;
            totalPayout += reward;
            emit RewardPaid(user, reward);
        }

        // Interactions: Single external call for the entire payout
        (bool sent,) = payable(user).call{value: totalPayout}("");
        if (!sent) revert TransferFailed();
        emit Released(user, amount);
    }

    receive() external payable {}
}
