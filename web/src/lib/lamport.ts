/**
 * Lamport one-time signatures over keccak256.
 *
 * Every convention here is mirrored in contracts/src/LamportRegistry.sol:
 *  - bit i of the digest is (digest >> (255 - i)) & 1, so bit 0 is the most significant
 *  - the commitment is keccak256 of the 512 public words, concatenated in order
 *  - the signed digest is bound to one chain and one contract
 */
import { AbiCoder, concat, hexlify, keccak256 } from "ethers";

/** 256 pairs of 32-byte values as 0x-prefixed hex, indexed [bit position][bit value]. */
export type KeyPairs = [string, string][];

/** One revealed 32-byte secret per bit of the digest. */
export type Signature = string[];

const BITS = 256;

function randomWord(): string {
  return hexlify(crypto.getRandomValues(new Uint8Array(32)));
}

export function generatePrivateKey(): KeyPairs {
  return Array.from({ length: BITS }, (): [string, string] => [randomWord(), randomWord()]);
}

export function derivePublicKey(privateKey: KeyPairs): KeyPairs {
  return privateKey.map(([zero, one]): [string, string] => [keccak256(zero), keccak256(one)]);
}

/** The 32-byte value that gets registered on-chain. */
export function hashPublicKey(publicKey: KeyPairs): string {
  return keccak256(concat(publicKey.flat()));
}

/** Binds a message hash to one deployment, so a signature cannot be replayed on another. */
export function computeDigest(messageHash: string, chainId: bigint, contractAddress: string): string {
  const encoded = AbiCoder.defaultAbiCoder().encode(
    ["uint256", "address", "bytes32"],
    [chainId, contractAddress, messageHash],
  );
  return keccak256(encoded);
}

function bitAt(digest: string, index: number): 0 | 1 {
  return ((BigInt(digest) >> BigInt(255 - index)) & 1n) === 1n ? 1 : 0;
}

/** A private key must sign exactly once. Callers are responsible for discarding it. */
export function sign(privateKey: KeyPairs, digest: string): Signature {
  return privateKey.map((pair, i) => pair[bitAt(digest, i)]);
}

export function verify(publicKey: KeyPairs, digest: string, signature: Signature): boolean {
  if (publicKey.length !== BITS || signature.length !== BITS) return false;
  return signature.every((secret, i) => keccak256(secret) === publicKey[i][bitAt(digest, i)]);
}
