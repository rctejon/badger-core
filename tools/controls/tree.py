[
    ("a block's stamp read past the end", "src/tree.rt",
     "b < self.blocks.len() && b < self.stamps.len()", "b < self.blocks.len()",
     "tree-impl-Column-update", {"in_bounds-value", "in_bounds-value-3"}),
]
