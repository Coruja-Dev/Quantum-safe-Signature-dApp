# Quantum-Safe Signature dApp

A Solidity verifier for **Lamport signatures**, a hash-based post-quantum signature scheme, with a TypeScript library that generates keys and signs messages.

> Lamport keys are *cryptographically* one-time: each reuse leaks more of the private key and rapidly destroys security. This contract *enforces* that property on-chain by burning each key after a single verification.

Ethereum accounts sign with ECDSA, which a large enough quantum computer running Shor's algorithm could break. See [why quantum-safe signatures](docs/WHY-QUANTUM.md) for the threat model.

## Status

| Part | State |
|---|---|
| TypeScript signing library | Done, tested |
| Solidity verifier | Done, tested, **not audited** |
| Testnet deployment | Script included, not deployed |
| Web frontend | Not built yet |

## How it works

1. **Generate** a keypair: 256 pairs of random 32-byte secrets. The public key is the hash of each one.
2. **Register** `keccak256(publicKey)` on-chain. The full public key is 16KB, so only this 32-byte commitment is stored.
3. **Sign** off-chain by revealing one secret per bit of the digest.
4. **Verify and consume** on-chain: the contract checks the public key against the commitment, checks all 256 secrets, then marks the key as used.

## Conventions

`web/src/lib/lamport.ts` and `contracts/src/LamportRegistry.sol` must agree on these:

- **Digest:** `keccak256(abi.encode(chainid, contractAddress, messageHash))`, so a signature cannot be replayed on another chain or deployment.
- **Bit order:** bit `i` is `(digest >> (255 - i)) & 1`. Bit 0 is the most significant.
- **Commitment:** `keccak256` of the 512 public key words, concatenated in order.

The TypeScript library produces the fixture that the Solidity tests verify, which checks that both sides agree.

## Running it

Requires [Foundry](https://getfoundry.sh) and Node 22.18 or newer. Clone with `--recurse-submodules`.

```bash
cd web
npm ci
npm test
```

```bash
cd contracts
forge test
```

The tests cover a valid signature, key reuse, unknown or altered keys, replay across chains and deployments, and fuzzed corruption of preimages and messages.

## Cost

| Operation | Gas |
|---|---|
| `register` | about 46,000 |
| `verifyAndConsume`, execution | about 1,000,000 |

The second figure comes from `forge test --gas-report`. A real transaction also pays for about 24KB of calldata, roughly 400,000 gas more. A signature is 8KB, against 65 bytes for ECDSA.

## Limitations

- **It does not make your Ethereum account quantum-safe.** Transactions to this contract are still signed with ECDSA.
- **A registration proves no ownership.** Anyone can register any commitment, including by front-running yours. The `registrant` in the event is informational.
- **Anyone can submit a signature** once it is public. They cannot change the message it signs.
- **Each key signs once.** The contract enforces this only for signatures it sees; the signer must never sign twice with the same key.
- Schemes built for real use, such as XMSS and SPHINCS+ (standardized as SLH-DSA), address the one-time limit.

## How this was built

Written with AI assistance (Claude Code).

## License

[PolyForm Strict License 1.0.0](LICENSE): noncommercial use only, with no distribution, changes or derivative works.
