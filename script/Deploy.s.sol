// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "forge-std/console.sol";
import "../src/MainVault.sol";
import "../src/SafeLock.sol";

contract DeployScript is Script {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);

        console.log("Deploying contracts from address:", deployer);

        vm.startBroadcast(deployerPrivateKey);

        // Deploy SafeLock, which automatically deploys MainVault in its constructor
        SafeLock safeLock = new SafeLock();

        vm.stopBroadcast();

        // Retrieve the MainVault address from the deployed SafeLock contract
        MainVault mainVault = MainVault(safeLock.mainVault());

        console.log("SafeLock deployed at:", address(safeLock));
        console.log("MainVault deployed at:", address(mainVault));
    }
}
