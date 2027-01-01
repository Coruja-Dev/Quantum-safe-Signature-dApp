// SPDX-License-Identifier: PolyForm-Strict-1.0.0
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {LamportRegistry} from "../src/LamportRegistry.sol";

/// @dev The fixture is produced by web/scripts/generate-fixture.ts.
contract LamportRegistryTest is Test {
    address constant REGISTRY = 0x1111111111111111111111111111111111111111;

    LamportRegistry registry;
    bytes32[2][256] pubkey;
    bytes32[256] sig;
    bytes32 messageHash;
    bytes32 pkHash;

    function setUp() public {
        vm.chainId(31337);
        deployCodeTo("LamportRegistry.sol:LamportRegistry", REGISTRY);
        registry = LamportRegistry(REGISTRY);

        string memory json = vm.readFile("test/fixtures/lamport.json");
        bytes32[] memory words = vm.parseJsonBytes32Array(json, ".publicKey");
        bytes32[] memory secrets = vm.parseJsonBytes32Array(json, ".signature");
        for (uint256 i = 0; i < 256; i++) {
            pubkey[i][0] = words[2 * i];
            pubkey[i][1] = words[2 * i + 1];
            sig[i] = secrets[i];
        }
        messageHash = vm.parseJsonBytes32(json, ".messageHash");
        pkHash = vm.parseJsonBytes32(json, ".pkHash");
    }

    function test_CommitmentMatchesJavaScript() public view {
        assertEq(keccak256(abi.encode(pubkey)), pkHash);
    }

    function test_VerifiesJavaScriptSignatureAndConsumesKey() public {
        registry.register(pkHash);
        assertTrue(registry.verifyAndConsume(pubkey, sig, messageHash));
        assertTrue(registry.consumed(pkHash));
    }

    function test_RevertWhen_KeyIsReused() public {
        registry.register(pkHash);
        registry.verifyAndConsume(pubkey, sig, messageHash);

        vm.expectRevert("key already used");
        registry.verifyAndConsume(pubkey, sig, messageHash);
    }

    function test_RevertWhen_KeyIsNotRegistered() public {
        vm.expectRevert("unknown key");
        registry.verifyAndConsume(pubkey, sig, messageHash);
    }

    function test_RevertWhen_PublicKeyDoesNotMatchCommitment() public {
        registry.register(pkHash);
        pubkey[7][1] = bytes32(uint256(pubkey[7][1]) ^ 1);

        vm.expectRevert("unknown key");
        registry.verifyAndConsume(pubkey, sig, messageHash);
    }

    function test_RevertWhen_RegisteredTwice() public {
        registry.register(pkHash);

        vm.expectRevert("already registered");
        registry.register(pkHash);
    }

    function test_RevertWhen_ReplayedOnAnotherDeployment() public {
        LamportRegistry other = new LamportRegistry();
        other.register(pkHash);

        vm.expectRevert("bad sig");
        other.verifyAndConsume(pubkey, sig, messageHash);
    }

    function test_RevertWhen_ReplayedOnAnotherChain() public {
        registry.register(pkHash);
        vm.chainId(1);

        vm.expectRevert("bad sig");
        registry.verifyAndConsume(pubkey, sig, messageHash);
    }

    function testFuzz_RevertWhen_AnyPreimageIsCorrupted(uint8 index, bytes32 mask) public {
        vm.assume(mask != bytes32(0));
        registry.register(pkHash);
        sig[index] ^= mask;

        vm.expectRevert("bad sig");
        registry.verifyAndConsume(pubkey, sig, messageHash);
        assertFalse(registry.consumed(pkHash));
    }

    function testFuzz_RevertWhen_MessageChanges(bytes32 otherMessage) public {
        vm.assume(otherMessage != messageHash);
        registry.register(pkHash);

        vm.expectRevert("bad sig");
        registry.verifyAndConsume(pubkey, sig, otherMessage);
    }
}
