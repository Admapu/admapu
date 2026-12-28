// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {Test} from "forge-std/Test.sol";
import {Deploy} from "../script/Deploy.s.sol";
import {DeployClaim} from "../script/DeployClaim.s.sol";
import {DeployForwarder} from "../script/DeployForwarder.s.sol";
import {DeployTransport} from "../script/DeployTransport.s.sol";
import {CLPc} from "../src/CLPc.sol";
import {ClaimCLPc} from "../src/ClaimCLPc.sol";
import {TransportBenefit} from "../src/TransportBenefit.sol";
import {MockZKPassportVerifier} from "../src/mocks/MockZKPassportVerifier.sol";

/// @dev Un solo test: vm.setEnv modifica el entorno de todo el proceso.
contract DeployScriptsTest is Test {
    function testScriptsAssignAdminAndForwarder() public {
        vm.warp(1_798_761_600); // 2027-01-01, CLPc calcula el año en el constructor
        address admin = makeAddr("nuevoAdmin");
        vm.setEnv("ADMIN", vm.toString(admin));
        vm.setEnv("FORWARDER_NAME", "AdmapuForwarder");
        vm.setEnv("CLAIM_AMOUNT", "1000000000000");
        vm.setEnv("TRANSPORT_BENEFIT_AMOUNT", "2000000000000");

        (address verifier, address registry, address token) = new Deploy().run();
        address forwarder = new DeployForwarder().run();

        vm.setEnv("TOKEN", vm.toString(token));
        vm.setEnv("IDENTITY_REGISTRY_ADAPTER", vm.toString(registry));
        vm.setEnv("FORWARDER", vm.toString(forwarder));

        ClaimCLPc claim = ClaimCLPc(new DeployClaim().run());
        TransportBenefit transport = TransportBenefit(new DeployTransport().run());

        assertEq(MockZKPassportVerifier(verifier).admin(), admin);
        assertEq(CLPc(token).defaultAdmin(), admin);
        assertTrue(CLPc(token).hasRole(CLPc(token).MINTER_ROLE(), admin));
        assertEq(claim.owner(), admin);
        assertTrue(claim.isTrustedForwarder(forwarder));
        assertEq(transport.admin(), admin);
        assertEq(address(claim.TOKEN()), token);
        assertEq(address(transport.TOKEN()), token);
    }
}
