// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {Script, console2} from "forge-std/Script.sol";
import {ClaimCLPc} from "../src/ClaimCLPc.sol";

contract DeployClaim is Script {
    function run() external returns (address claim) {
        address admin = vm.envAddress("ADMIN");
        address token = vm.envAddress("TOKEN");
        address identityRegistry = vm.envAddress("IDENTITY_REGISTRY_ADAPTER");
        uint256 claimAmount = vm.envUint("CLAIM_AMOUNT");
        // El forwarder queda fijo en el constructor de ClaimCLPc: debe existir antes de este deploy.
        address trustedForwarder = vm.envAddress("FORWARDER");

        vm.startBroadcast(admin);

        ClaimCLPc c = new ClaimCLPc(token, identityRegistry, claimAmount, admin, trustedForwarder);

        vm.stopBroadcast();

        console2.log("Admin:", admin);
        console2.log("Token:", token);
        console2.log("IdentityRegistryAdapter:", identityRegistry);
        console2.log("ClaimAmount:", claimAmount);
        console2.log("TrustedForwarder:", trustedForwarder);
        console2.log("Claim:", address(c));

        return address(c);
    }
}
