// SPDX-License-Identifier: PolyForm-Strict-1.0.0
pragma solidity ^0.8.24;

/// @title LamportRegistry
/// @notice Verifies Lamport one-time signatures and burns each key after one use.
/// @dev Demonstration code, not audited.
contract LamportRegistry {
    mapping(bytes32 pkHash => bool) public registered;
    mapping(bytes32 pkHash => bool) public consumed;

    event KeyRegistered(address indexed registrant, bytes32 indexed pkHash);
    event Verified(bytes32 indexed pkHash, bytes32 messageHash);

    /// @notice Commits to a public key. The registrant is informational only and grants no rights.
    /// @param pkHash keccak256 of the 512 public key words
    function register(bytes32 pkHash) external {
        require(!registered[pkHash], "already registered");
        registered[pkHash] = true;
        emit KeyRegistered(msg.sender, pkHash);
    }

    /// @notice Verifies a signature over `messageHash` and permanently consumes the key.
    /// @dev Reverts on any failure, so an invalid signature never consumes a key.
    function verifyAndConsume(bytes32[2][256] calldata pubkey, bytes32[256] calldata sig, bytes32 messageHash)
        external
        returns (bool)
    {
        bytes32 pkHash = keccak256(abi.encode(pubkey));
        require(registered[pkHash], "unknown key");
        require(!consumed[pkHash], "key already used");

        uint256 digest = uint256(digestOf(messageHash));
        for (uint256 i = 0; i < 256; i++) {
            // Bit 0 is the most significant bit.
            uint256 bit = (digest >> (255 - i)) & 1;
            require(keccak256(abi.encodePacked(sig[i])) == pubkey[i][bit], "bad sig");
        }

        consumed[pkHash] = true;
        emit Verified(pkHash, messageHash);
        return true;
    }

    /// @notice The value that is actually signed: the message bound to this chain and contract.
    function digestOf(bytes32 messageHash) public view returns (bytes32) {
        return keccak256(abi.encode(block.chainid, address(this), messageHash));
    }
}
