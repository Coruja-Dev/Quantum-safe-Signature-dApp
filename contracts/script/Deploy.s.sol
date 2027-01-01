// SPDX-License-Identifier: PolyForm-Strict-1.0.0
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {LamportRegistry} from "../src/LamportRegistry.sol";

contract Deploy is Script {
    function run() external returns (LamportRegistry registry) {
        vm.startBroadcast();
        registry = new LamportRegistry();
        vm.stopBroadcast();
        console.log("LamportRegistry:", address(registry));
    }
}
