# Why Quantum-Safe Signatures?

This document explains the threat this project addresses, why Ethereum's current signatures are vulnerable, why hash-based signatures survive, and what the honest tradeoffs are. It's the threat model behind the code.

---

## The threat: Shor's algorithm vs. ECDSA

Ethereum accounts sign transactions with **ECDSA over the secp256k1 curve**. The security of ECDSA rests on the **elliptic-curve discrete-logarithm problem**: given a public key (a point on the curve), recovering the private key (the scalar that produced it) is believed to be infeasible for classical computers.

A large, fault-tolerant quantum computer running **Shor's algorithm** solves the discrete-logarithm problem in polynomial time. That means it can derive a private key directly from the corresponding public key — breaking the assumption ECDSA depends on.

This is not a brute-force speedup. It is a structural break: the hard problem stops being hard.

### Why this is sharper on Ethereum specifically

On Ethereum, a transaction signature allows the signer's public key to be *recovered* from the signature itself (that's how `ecrecover` works). So the moment an address sends its first transaction, its public key is effectively public.

A quantum adversary who can run Shor's algorithm could therefore take the exposed public key of any address that has ever transacted, compute its private key, and forge transactions from it. Addresses that have transacted are the exposed ones — which, in practice, is nearly every address holding value.

---

## The defense: hash-based signatures

**Lamport signatures** — and their descendants Winternitz (WOTS), XMSS, and SPHINCS+ — don't rely on discrete logarithms or any other structure that Shor's algorithm attacks. Their security rests only on properties of a cryptographic hash function, chiefly **preimage resistance**: given a hash output, you can't find an input that produces it.

Because the message is hashed before signing, **collision resistance** matters too when someone else can choose what you sign. Two messages with the same hash share the same signature, so an attacker who finds such a pair can get you to sign one and present it as the other. For a 256-bit hash, finding a collision takes about 2^128 classical work.

### How Lamport works (the short version)

- A **private key** is 256 pairs of random values (one pair per bit of a 256-bit message hash) — 512 secret values total.
- The **public key** is the hash of each of those 512 values.
- To **sign** a message, hash it, then for each bit of that hash reveal one value from the corresponding pair: the first value if the bit is 0, the second if it's 1.
- To **verify**, hash each revealed value and check it matches the committed public-key half for that bit.

Because signing reveals half of your private key, **a Lamport key is one-time**. A second signature reveals more of it: for two typical messages, both values are exposed in about half of the 256 positions. That does not let an attacker forge a third signature immediately (it still takes about 2^128 classical hash attempts to find a message that fits), but security falls quickly with each further signature. This project turns that fragility into a feature by enforcing single use on-chain.

### Why quantum computers don't break it

The best known quantum attack on a hash function is **Grover's algorithm**, which offers only a **quadratic** speedup for searching for a preimage. A quadratic speedup against a 256-bit hash reduces its effective security to about **128 bits** — still far beyond reach. There is no Shor-style polynomial break for preimage search. For collisions, the best known quantum algorithm (Brassard–Høyer–Tapp) needs about 2^85 operations in theory, but it assumes an enormous quantum-accessible memory. Hashing degrades gracefully under quantum attack where discrete-log-based schemes collapse.

---

## Honest tradeoffs

Hash-based signatures are quantum-resistant, but they are not free. Stating the costs plainly is the point:

- **Signature size.** A Lamport signature is 256 × 32 bytes ≈ **8KB**. ECDSA signatures are 65 bytes. That's a ~125× increase.
- **On-chain cost.** Verification pushes the full public key and signature through calldata and runs 256 keccak operations, making it **gas-heavy** compared to the single `ecrecover` precompile.
- **One-time use.** Classic Lamport keys must never sign twice. Managing that for anything beyond a demo requires key-tracking infrastructure.
- **The account is still ECDSA.** The transactions that register and verify a key are signed with ECDSA, so this project does not protect the sender's Ethereum account from a quantum attacker. It shows that a contract can verify a post-quantum signature.

### What real systems use

The production answer to these limits:

- **WOTS+** compresses signatures by signing several bits at once.
- **XMSS** is a stateful scheme that organizes many one-time keys under a single Merkle root, giving you many signatures from one public key — at the cost of having to track which keys are spent.
- **SPHINCS+** is *stateless* (no spent-key bookkeeping) and has been standardized by **NIST as SLH-DSA**, making it a leading real-world post-quantum signature standard.

This project implements plain Lamport deliberately: it's the clearest possible demonstration of the core idea — security from hashing alone — without the added machinery of the schemes built on top of it.

---

## Summary

| | ECDSA (secp256k1) | Lamport (hash-based) |
|---|---|---|
| Security rests on | Elliptic-curve discrete log | Hash preimage resistance |
| Quantum attack | Shor — polynomial-time break | Grover — quadratic speedup only |
| Quantum-safe? | No | Yes |
| Signature size | 65 bytes | ~8KB |
| Reusable key? | Yes | No (one-time) |

The takeaway: the thing that makes a signature quantum-safe is building it on a problem quantum computers *don't* make easy. Hashing qualifies; discrete logarithms don't.
