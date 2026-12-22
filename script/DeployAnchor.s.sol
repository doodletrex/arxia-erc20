// SPDX-License-Identifier: MIT
pragma solidity 0.8.34;

import { Script, console2 } from "forge-std/Script.sol";
import { ArxiaAnchor } from "../contracts/anchor/ArxiaAnchor.sol";

/// @notice Deploys ArxiaAnchor. It takes no constructor arguments and has no
///         admin, so the deployer gains no privilege over it.
contract DeployAnchor is Script {
    function run() external returns (ArxiaAnchor anchors) {
        vm.startBroadcast();
        anchors = new ArxiaAnchor();
        vm.stopBroadcast();
        console2.log("ArxiaAnchor", address(anchors));
    }
}
