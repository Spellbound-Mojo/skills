# Ownership, immutability and data movement

```text
FOR every significant value, IDENTIFY its owner, aliases, representation, and
next consumer. Optimize the whole path, not only arithmetic.

CHOOSE by use:
- READ while the owner stays alive → immutable borrow or origin-preserving view.
- ONE next consumer → transfer ownership with ^; preserve error-path disposal.
- SEVERAL consumers → audited immutable shared representation.
- PRIVATE build/update → exclusive local mutation without exposing aliases.
- INDEPENDENT value → explicit copy; justify why borrowing/sharing is insufficient.

WHEN the compiler rejects ownership or borrowing, CHANGE the contract using the
rules above. NEVER silence it with Copyable on a unique capability, origin
erasure, address casts, or an unaudited thread-transfer assertion.
```

## Ownership contracts

Review borrows for escape and conflicting mutation. Audit shared representations
for nested handles, reclamation, and reference-count costs. Account for the
semantics and cost of every deliberate copy.

Immutability is a contract about observable state. Mojo's `var` syntax does not
imply that a public value must be mutable. Conversely, an immutable borrow of a
handle does not establish immutability of the foreign object behind it.

Default to move-only request data, buffers, closures, and one-shot work. Copying
an `ArcPointer` shares its target; apply [worker safety](effects-concurrency.md)
before cross-thread sharing. Use `Indirect` or `Node` only when its contract fits;
do not heap-allocate a small inline value merely to appear functional.

Keep spans, pointers, and callback views tied to their source origins. Narrow FFI
adapters must state and test invariants the compiler cannot express. Isolate and
document any normalization workaround, establish exact type equality, and never
treat it as origin or thread-safety evidence.

## Remove needless movement

At each stage boundary, ask whether the consumer can use the existing allocation
or representation. Review:

- full-state snapshots, repeated `List`/`Dict` copies, and serialization solely to
  cross an internal function boundary;
- copying a source to obtain ownership when the caller can transfer it;
- repeatedly materializing lazy pipelines, rebuilding normalized data, or
  gathering and scattering the same fields;
- callbacks copied per element, copied captured state, and implicit copies of
  large aggregates;
- front removal from arrays, prefix compaction, repeated allocation, poor
  locality, and unnecessary host/device transfers;
- recomputation of identities, metadata or costs that remain valid unchanged.

Use views, streaming, consuming folds, capacity reservation, appropriate queues,
chunking and representation-preserving composition where they improve the actual
path. Avoid allocating an intermediate collection when the next stage only needs
a reduction. Retain a snapshot or materialize a sequence when its semantics need
isolation, reuse, indexing, a stable view or a different layout; explain the cost.

Choose `Choice` for suitable inline alternatives and `Node` for supported shared
inductive structure. Node sharing avoids deep copies but still has allocation and
reference-count costs. Sharing can also retain more memory than a small deliberate
copy. A copy of a handle and a copy of its payload are different operations.

Use the [callback guide](callback-selection.md) to choose receiver access and
capture storage. Consuming an iterator does not itself mean consuming the
collection it borrows. State what is borrowed, consumed and destroyed for both
callbacks and their payloads.

## Measure the actual costs

Follow the [chaining rules](railway-oriented-programming.md) for composition. Fluent syntax
does not imply lazy evaluation, fusion or allocation-free execution.

Keep temporary mutation within an owned transition or builder and publish the
finished value. `State` can transfer owned storage through transitions without
cloning it. Persistent updates are useful when history or sharing requires them;
functional programming does not require copying an entire collection per update.

Measure claims using representative workloads and the selected optimized compiler.
Record allocations, bytes copied or transferred, peak retained memory, throughput,
latency and compile-time/code-size costs where relevant. Compare against a simple
baseline; do not claim zero overhead from abstraction choice alone. Test buffer
identity or copy/destructor counts when those are contractual properties, and use
benchmarks for broader performance claims.

The [move-only pipeline example](../examples/owned_pipeline.mojo) checks that two
transformations retain a buffer allocation. This is one ownership guarantee, not
a general claim that all pipelines allocate nothing. The
[State example](../examples/state_and_iteration.mojo) checks a move-only update
and a borrowed projection using the same allocation. Upstream
[ownership contracts](https://github.com/Spellbound-Mojo/fp_mojo/blob/7d9465af1b4df96a4a3244c955605d01a63a7de5/docs/content/start/ownership.md)
explain the relevant callback and payload distinctions.
