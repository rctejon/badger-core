[
    ("two systems may both read and write a component", "src/step.rt",
     "ours && (theirs || has(other.reads, c))", "ours && theirs",
     "step-impl-Access-independent", {"loop-c-preserved"}),
    ("a system may write what it only reads", "src/step.rt",
     "if !has(self.access.writes, component) {", "if !self.may_read(component) {",
     "step-impl-View-write", {"returns-clause-declared", "returns-clause-refused"}),
    ("an order may name a system twice", "src/step.rt",
     "earlier >= systems.len() || earlier == later", "earlier >= systems.len()",
     "step-allowed", {"loop-i-preserved"}),
]
