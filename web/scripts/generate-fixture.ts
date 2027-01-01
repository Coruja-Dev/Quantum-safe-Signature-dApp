// Writes the signature that the Foundry tests verify, proving both implementations agree.
// Run with: npm run fixture
import { mkdirSync, writeFileSync } from "node:fs";
import { id } from "ethers";
import {
  computeDigest,
  derivePublicKey,
  generatePrivateKey,
  hashPublicKey,
  sign,
} from "../src/lib/lamport.ts";

// The Foundry test deploys the registry at this address on this chain.
const CHAIN_ID = 31337n;
const REGISTRY = "0x1111111111111111111111111111111111111111";

const privateKey = generatePrivateKey();
const publicKey = derivePublicKey(privateKey);
const messageHash = id("quantum-safe fixture");
const signature = sign(privateKey, computeDigest(messageHash, CHAIN_ID, REGISTRY));

const directory = new URL("../../contracts/test/fixtures/", import.meta.url);
mkdirSync(directory, { recursive: true });
writeFileSync(
  new URL("lamport.json", directory),
  JSON.stringify(
    { messageHash, pkHash: hashPublicKey(publicKey), publicKey: publicKey.flat(), signature },
    null,
    2,
  ) + "\n",
);
console.log("Fixture written to contracts/test/fixtures/lamport.json");
