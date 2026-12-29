# Badger state hash, version 1

Integers only. All sums and products are modulo 2^64. Two worlds are compared by one 64-bit number, and by the numbers below it
to find the block that differs. This is a check against mistakes, not against an attacker.

## Constants
The first 64 bits after the point of the square roots of 3, 5, 7, 11, 13 and 17 (all odd):

| Name | Value | Name | Value |
|---|---|---|---|
| K0 | `bb67_ae85_84ca_a73b` | K3 | `510e_527f_ade6_82d1` |
| K1 | `3c6e_f372_fe94_f82b` | K4 | `9b05_688c_2b3e_6c1f` |
| K2 | `a54f_f53a_5f1d_36f1` | K5 | `1f83_d9ab_fb41_bd6b` |

## Small steps
- **mix(x):** `x = (x ^ x>>32) * K0`, then `x = (x ^ x>>29) * K2`, then `x ^ x>>32`. Different inputs always give different outputs.
- **child_seed(seed, i)** = `mix(seed + K4 + i)`: the seed of child number `i`, counted from 0.
- **start(seed, n)** = `mix(mix(seed + K5) + n)`: begins a list of `n` things.
- **join(h, next)** = `mix(h + next)`: adds the next one. Order matters.

## Leaf: one block of a column
Input: a seed and `n` words of 32 bits. A signed word counts as its two's-complement bits.
1. Add zero words until the count is a multiple of 8 (none if it already is; `n = 0` stays empty). `n` itself doesn't change.
2. Four lanes start as `mix(seed + K0)`, `mix(seed + K1)`, `mix(seed + K2)`, `mix(seed + K3)`.
3. For each 8 words `w0..w7`, lane `j` takes `v = w[2j] + 2^32 * w[2j+1]` (the first word is the low half: little-endian):
   `lane = rotate_left(lane + v * K3, 31) * K1`.
4. `h = start(seed, n)`, then `h = join(h, lane)` for lanes 0, 1, 2, 3.

A row of several words gives them in order: x, y, z, then the next row's x.

## Tree
- **Column:** cut into blocks of 1,024 rows (the last may be shorter; an empty column has 0 blocks). `h = start(seed, blocks)`, then
  `h = join(h, leaf(child_seed(seed, b), block b))` for each block in order.
- **Table:** `h = start(seed, columns)`, then join each column's hash, made with the seed `child_seed(seed, c)`.
- **World:** the same over the tables, with `child_seed(root, t)`. badger-ecs's `reference/STATE.md` says which tables, columns and other parts there are, and in which order. `src/tree.rt` computes it.

## Why it looks like this
- **Any change inside one 64-bit word always changes the leaf.** Each lane step can be undone if the rest is known, and so can `join`. So a
  single flipped bit can't be missed. For larger changes a collision is possible, about 1 in 2^64 for unrelated data.
- **Both multiplications of step 3 are needed.** Two cheaper versions failed the collision tests: `rotate_left(lane + v, 29) * K1`
  (8,350 collisions in 818,560 blocks with two bits set) and `(x ^ x>>32) * K1` with `x = lane + v` (75). A few flipped bits could become
  the lane's top bit alone, and one bit of its next word undid that. `v * K3` spreads small changes first. It cost no measurable time.

## In this repo
- `src/hash.rt` computes it. `specs/Hash.antt` has steps 1 to 4 and the node as formulas, and Rattle proves that the code equals them.
- `reference/hash.py` is a second, independent program for it, in Python.
- `tests/known/vectors.txt` has frozen results. **They never change.** A different definition is version 2, with a name of its own.
