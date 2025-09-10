# SafeLock & MainVault Smart Contracts

This repository contains two Solidity smart contracts, `SafeLock.sol` and `MainVault.sol`, designed to implement a secure, time-based cryptocurrency locking mechanism.

## Project Overview

- **`SafeLock.sol`**: This is the user-facing contract. It allows users to deposit and lock Ether for a set duration. It manages the locking logic and calculates penalties for early withdrawals.
- **`MainVault.sol`**: A secure backend vault that holds the deposited funds. It is exclusively controlled by the `SafeLock.sol` contract and is responsible for managing deposits, penalties, and fund releases. The design follows the **Checks-Effects-Interactions** security pattern to prevent re-entrancy vulnerabilities.

---

## Getting Started

This project uses **Foundry** for development, testing, and deployment.

### Prerequisites

You'll need to have Foundry installed. Follow the instructions on the [official Foundry website](https://book.getfoundry.sh/getting-started/installation).

### Installation

1.  Clone the repository and navigate to the project directory.
2.  Install the project's dependencies:
    ```bash
    forge install
    ```

---

## Testing

To ensure the contracts are functioning correctly, you can run the full test suite.

```bash
forge test -vvv