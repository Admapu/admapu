// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {Script, console2} from "forge-std/Script.sol";
import {ERC2771Forwarder} from "@openzeppelin/contracts/metatx/ERC2771Forwarder.sol";

contract DeployForwarder is Script {
    function run() external returns (address forwarder) {
        address admin = vm.envAddress("ADMIN");
        string memory forwarderName = vm.envString("FORWARDER_NAME");

        vm.startBroadcast(admin);

        ERC2771Forwarder f = new ERC2771Forwarder(forwarderName);

        vm.stopBroadcast();

        console2.log("Deployer:", admin);
        console2.log("ForwarderName:", forwarderName);
        console2.log("Forwarder:", address(f));

        return address(f);
    }
}
