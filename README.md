# badger-core

Fixed-tick simulation loop, system ordering, state hashing, and step(world, inputs) for Badger Engine

## Role in Badger Engine

This is the simulation heart: the fixed-tick loop, system ordering, state hashing, and the `step(world, inputs)` function that advances the world.

Part of [Badger Engine](https://github.com/rctejon/badger), a pure-Rattle 3D game engine.

## Status

The state hash, the tree over a whole state, and the tick are done. Systems run on one thread.

- **`hash`**: a fast 64-bit hash of columns, in blocks of 1,024 rows. [`HASH.md`](HASH.md) defines it. Rattle proves that the code computes that definition.
  How well it spreads and that it doesn't collide on simple data is tested, not proved.
- **`tree`**: the hash of a whole `State` of [badger-ecs](https://github.com/rctejon/badger-ecs), as its `reference/STATE.md` defines it. A tree keeps the
  hash of every block, and reads only the columns' blocks that were written since. `compare` names the first difference of two states: the part, the table's components,
  the component and the block. That it is the hash of `STATE.md` is tested against the Python model, not proved.
- **`clock`**: how many ticks to run for the time that went by. Proved to lose no time.
- **`step`**: a game gives its systems (`Game`), and `Sim::step` runs each of them once and then commits their commands. A system declares the components
  that it reads and writes, and its `View` lends it no others. That is proved, and so is that `allowed` only takes orders in which systems that
  depend on each other keep their places. That every allowed order gives the same state is tested, not proved.

In the [build VM](https://github.com/rctejon/badger/tree/main/vm):

| Command | What it does |
|---|---|
| `tools/check.sh` | Checks every proof, and that the source has no floats and no way around the proofs |
| `tools/known-tests.sh` | Compares the code and a Python reference with frozen results, looks for collisions in 3.6 million inputs, and times 3 MB |
| `tools/world-tests.sh` | Compares the tree with the Python model after 11,700 commits. Checks shuffled systems, flipped bits and cached hashes, and times a world of 100,000 entities |
| `tools/negative-control.sh` | Breaks the crate in nine ways, and confirms that each one is rejected for the right reason |

They need [badger-math](https://github.com/rctejon/badger-math) and badger-ecs beside this folder, or `MATH_DIR` and `ECS_DIR`. Each exits with 0 only if all is well.
