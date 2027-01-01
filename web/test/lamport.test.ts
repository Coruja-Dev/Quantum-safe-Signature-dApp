import { id } from "ethers";
import { describe, expect, it } from "vitest";
import {
  computeDigest,
  derivePublicKey,
  generatePrivateKey,
  hashPublicKey,
  sign,
  verify,
} from "../src/lib/lamport.ts";

const privateKey = generatePrivateKey();
const publicKey = derivePublicKey(privateKey);
const digest = id("hello");
const signature = sign(privateKey, digest);

describe("lamport", () => {
  it("verifies its own signature", () => {
    expect(verify(publicKey, digest, signature)).toBe(true);
  });

  it("rejects a different digest", () => {
    expect(verify(publicKey, id("goodbye"), signature)).toBe(false);
  });

  it("rejects a tampered signature", () => {
    const tampered = [...signature];
    tampered[100] = id("forged");
    expect(verify(publicKey, digest, tampered)).toBe(false);
  });

  it("reads bit 0 as the most significant bit", () => {
    const topBitOnly = "0x80" + "00".repeat(31);
    const revealed = sign(privateKey, topBitOnly);
    expect(revealed[0]).toBe(privateKey[0][1]);
    expect(revealed[1]).toBe(privateKey[1][0]);
    expect(revealed[255]).toBe(privateKey[255][0]);
  });

  it("produces a 32-byte commitment", () => {
    expect(hashPublicKey(publicKey)).toMatch(/^0x[0-9a-f]{64}$/);
  });

  it("gives each chain and contract its own digest", () => {
    const a = "0x1111111111111111111111111111111111111111";
    const b = "0x2222222222222222222222222222222222222222";
    const base = computeDigest(digest, 1n, a);
    expect(computeDigest(digest, 2n, a)).not.toBe(base);
    expect(computeDigest(digest, 1n, b)).not.toBe(base);
  });
});
