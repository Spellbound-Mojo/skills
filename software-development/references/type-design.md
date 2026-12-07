# Types that enforce invariants

```text
FOR every representation:
- ENFORCE its invariant through construction and supported operations.
- NAME each guarantee's source: compiler, construction rule, runtime check,
  or caller obligation.
- DO NOT claim a guarantee supplied only by naming or convention.
```

## Closed alternatives and validated values

```text
- COEXISTING facts → product type.
- ALTERNATIVES → sum type.
- ABSENCE → Optional; EXPECTED FAILURE → Result.
- CLOSED CONSTRUCTORS → Choice or a domain-specific closed sum.
- INCOMPATIBLE units, identifiers, capabilities, or resource states → distinct
  types.
- EXTERNAL input → parse and validate once at the boundary.
- ONE-SHOT transition → consuming operation.
```

Do not use status fields plus optional values/errors that permit contradictory
states. Absence, invalid input, failure, and cancellation are different outcomes.
Follow [Railway-Oriented Programming](railway-oriented-programming.md) for
validation and dependent work.

A successful predicate does not refine the static type. Constructors must
establish the invariant; every supported mutator must preserve it. Check actual
access and construction rules: an underscore-prefixed field is not proof. A
consumed resource must not expose an operation that assumes it is open. Never
add `Copyable` to a unique capability for convenience.

## Exhaustive elimination

```text
- FOR a supported closed sum, USE fp.match with every constructor.
- WHEN a new variant must force a caller decision, WRITE an explicit case.
- USE a catch-all only if it is correct for every current and future variant.
- KEEP functional-core clauses pure.
- DO NOT treat a guarded clause as coverage; it may decline.
```

`fp.match` checks constructor coverage at compile time. It does not establish
callback correctness, purity, or termination. Explicit borrowed context exposes
dependencies but does not prove purity. Changes to a public closed sum can break
callers.

`fp.match` is a borrowing operation. Matching an inline `Choice`, `Result` or
`Optional` lends its stored payload. For `Node`, fields taken as stored follow
the documented copy/share behavior; evaluated recursive fields supply traversal
results. Use consuming operations such as `fold_owned`, `unwrap` or `take` when
ownership must leave the container. Exhaustive matching is not a universal
zero-copy consuming eliminator.

## Finite structural traversal

The supported `Node[F]` construction interface builds immutable values from
already-existing children. This produces finite acyclic structures with possible
sharing. Recursive positions are declared through the supported `Data` layer
forms, including `R`, `List[R]` and `Optional[R]`.

```text
- FOR supported Node[F], USE structural fp.match or an fp_mojo fold.
- DO NOT hand-write recursive pointer walking.
- FOR Next, CHOOSE a value of strictly smaller height.
- FOR a cyclic graph, USE explicit work storage, visited state, a work bound,
  and a progress condition.
```

The matching engine evaluates strict children on an explicit stack. `Next`
currently aborts when its height does not decrease. This establishes progress
over supported finite structures only when user callbacks finish.

These guarantees have precise limits:

| Claim | What establishes it | What it does not establish |
|---|---|---|
| Every constructor is handled | Compile-time `fp.match` coverage | Correct results or total callbacks |
| Supported `Node` structure is finite and acyclic | Immutable construction from existing children | Validity of arbitrary pointer graphs or custom protocol implementations |
| Structural matching progresses | Strict-child traversal and decreasing-height `Next` check | Termination of loops, nested matches or general recursion inside clauses |
| Traversal avoids native recursive stack growth | The matching engine's explicit work stack | Constant heap use or unlimited capacity |
| Shared values cannot be structurally rewritten in place | Supported immutable node interface | Deep immutability of an opaque mutable handle stored as a payload |

Do not claim inductive guarantees for cyclic graphs. For unfolding, search,
fixpoint iteration or `tail_rec_m`, state the decreasing measure, finite bound,
convergence assumptions or cooperative cancellation policy. Stack safety alone
does not prove termination.

## Algebraic contracts

State the laws a generic algorithm needs: associativity, identity, ordering,
equality, purity, termination or error accumulation. Test representative laws and
edge cases, including empty input, repeated/shared children and deep structures.
Custom implementations of protocols must satisfy the semantic laws, not only
compile with the expected methods.

A parallel regrouping of a reduction requires a lawful associative operation and
compatible observation order. Floating-point addition is not exactly associative;
choose and document a reproducibility or error contract. Memoization requires a
valid identity/key and a callback whose observations may safely be reused.

See [the executable type example](../examples/types_and_traversal.mojo) and
[the missing-case rejection](../examples/compile_fail/missing_case.mojo).
The API guarantees were checked against the upstream
[matching architecture](https://github.com/Spellbound-Mojo/fp_mojo/blob/7d9465af1b4df96a4a3244c955605d01a63a7de5/docs/content/architecture/matching.md)
and [inductive tutorial](https://github.com/Spellbound-Mojo/fp_mojo/blob/7d9465af1b4df96a4a3244c955605d01a63a7de5/docs/content/tutorial/recursion.md).
Recheck these contracts when upgrading the pinned revision.
