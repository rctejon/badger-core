# badger-core

Fixed-tick simulation loop, system ordering, state hashing, and step(world, inputs) for Badger Engine

## Role in Badger Engine

This is the simulation heart: the fixed-tick loop, system ordering, state hashing, and the `step(world, inputs)` function that advances the world.

Part of [Badger Engine](https://github.com/rctejon/badger), a pure-Rattle 3D game engine.

## Status

Early stage. The state hash is done; the loop and the tree over a whole world come next.

- **`hash`**: a fast 64-bit hash of columns, in blocks of 1,024 rows, and the steps that combine blocks into a tree, so two worlds that
  differ can be compared down to the block. [`HASH.md`](HASH.md) defines it. Rattle proves that the code computes that definition, with no goal left open.
  How well it spreads and that it doesn't collide on simple data is tested, not proved.

In the [build VM](https://github.com/rctejon/badger/tree/main/vm):

| Command | What it does |
|---|---|
| `tools/check.sh` | Checks every proof, and that the source has no floats and no way around the proofs |
| `tools/known-tests.sh` | Compares the code and a Python reference with frozen results, looks for collisions in 3.6 million inputs, and times 3 MB |
| `tools/negative-control.sh` | Breaks the crate in five ways, and confirms that each one is rejected for the right reason |

They need [badger-math](https://github.com/rctejon/badger-math) beside this folder, or `MATH_DIR`. Each exits with 0 only if all is well.
