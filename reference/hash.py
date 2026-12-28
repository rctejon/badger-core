"""The state hash of HASH.md, version 1, in Python. Run it to print the vectors of tests/known/vectors.txt."""
import struct
M = (1 << 64) - 1
K = [0xbb67_ae85_84ca_a73b, 0x3c6e_f372_fe94_f82b, 0xa54f_f53a_5f1d_36f1,
     0x510e_527f_ade6_82d1, 0x9b05_688c_2b3e_6c1f, 0x1f83_d9ab_fb41_bd6b]

def mix(x):
    x = (x ^ x >> 32) * K[0] & M
    x = (x ^ x >> 29) * K[2] & M
    return x ^ x >> 32

def child_seed(seed, index): return mix(seed + K[4] + index & M)
def start(seed, count): return mix(mix(seed + K[5] & M) + count & M)
def join(so_far, nxt): return mix(so_far + nxt & M)

def leaf(seed, words):  # words: ints, taken modulo 2^32
    data = b"".join(struct.pack("<I", w & 0xffff_ffff) for w in words)
    data += bytes(-len(data) % 32)
    lanes = [mix(seed + k & M) for k in K[:4]]
    for i, (word,) in enumerate(struct.iter_unpack("<Q", data)):
        x = lanes[i % 4] + word * K[3] & M
        lanes[i % 4] = (x << 31 & M | x >> 33) * K[1] & M
    h = start(seed, len(words))
    for lane in lanes: h = join(h, lane)
    return h

def node(seed, children):
    h = start(seed, len(children))
    for child in children: h = join(h, child)
    return h

def column(seed, words, width):  # width: words in a row
    size = 1024 * width
    parts = [words[i:i + size] for i in range(0, len(words), size)]
    return node(seed, [leaf(child_seed(seed, i), part) for i, part in enumerate(parts)])

if __name__ == "__main__":
    def show(name, h): print("vector", name, "_".join(f"{h:016x}"[i:i + 4] for i in (0, 4, 8, 12)))
    w = [i * 0x9e37_79b1 & 0xffff_ffff for i in range(6200)]
    show("mix(1)", mix(1)); show("child_seed(7, 3)", child_seed(7, 3)); show("join(start(7, 2), 5)", join(start(7, 2), 5))
    for s, n in [(0, 0), (0, 1), (1, 1), (0, 7), (0, 8), (0, 9), (42, 1024), (42, 3072), (42, 3000)]:
        show(f"leaf seed {s} words {n}", leaf(s, w[:n]))
    show("leaf seed 0 zeros 8", leaf(0, [0] * 8))
    show("node seed 3 children 5 6 7", node(3, [5, 6, 7]))
    show("leaf seed 11 words -1 2 -3", leaf(11, [-1, 2, -3]))
    for n, r in [(0, 1), (1024, 1), (1025, 1), (3072, 3), (6200, 3), (6200, 2)]:
        show(f"column seed 9 words {n} width {r}", column(9, w[:n], r))
