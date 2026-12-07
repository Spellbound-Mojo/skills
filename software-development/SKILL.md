---
name: software-development
description: >-
  Design, implement, and review Mojo libraries using functional programming and
  fp_mojo nightly. Use for new APIs, data models, algorithms, state transitions,
  effect boundaries, resource lifecycles, concurrent work, and performance or
  ownership reviews. Covers typed errors, exhaustive matching, finite structural
  traversal, ownership, data movement, Railway-Oriented Programming, structured
  concurrency, design boundaries, deduplication, and forbidden antipatterns.
---

# Functional development of Mojo libraries

Before development, install the official Modular skills:

```sh
npx skills add modular/skills
```

Read every applicable installed `SKILL.md`: always `mojo-syntax`, plus the
official GPU, Python-interop, project-creation, or MAX skills when relevant.
Check the project's compiler and `fp_mojo` nightly revision before adapting code.

## Workflow

1. Identify the changed invariant, owners, outcomes, and effects.
2. Before adding a function, search for existing functionality and follow
   [Design boundaries and deduplication](references/design-boundaries.md).
   Call the matching public operation; never copy its implementation or import
   private internals.
3. Choose the primitives below and open their
   [recipes](references/primitive-selection.md).
4. Read only the relevant contract and antipattern sections from the routing
   table. Do not load the entire antipatterns guide for an unrelated task.
5. Adapt the linked executable example. Keep test helpers in tests, preserve API
   behavior, and remove superseded implementations.
6. Run the relevant [verification](references/verification.md). Report the
   compiler, dependency revision, results, and unverified guarantees.

Record justified exceptions beside the affected contract. Never silence an
ownership, origin, or transfer diagnostic with an unchecked escape.

## Choose a primitive

| Need | Primitive | First action |
|---|---|---|
| Pure calculation | Ordinary `def` | Borrow to read; consume private storage to update. |
| Typed rejection | `Result[T, E]` | Return typed `Err`; chain `ensure`, `flat_map`, and `map`. |
| Pure owned-state updates | `State[S]` | Use `modify` and `inspect`. |
| External effects | `IO` | Put effects in callbacks; choose synchronous or asynchronous execution. |
| Acquisition and release | Resource scope | Pair acquisition with release before exposing the body. |
| One-pass sequence | Lazy iteration | Start with `iterated`; finish with a fold or search. |
| Independent jobs | Bounded traversal | Return async IO and set `par_traverse_n` explicitly. |

## Read only what applies

| Task | Contract | Antipattern sections |
|---|---|---|
| New function, helper, module, or duplicate mechanism | [Design boundaries](references/design-boundaries.md) | None by default |
| Typed errors, outcomes, recovery, or chains | [Result](references/railway-oriented-programming.md), [types](references/type-design.md) | [1](references/antipatterns.md#1-stringly-typed-errors), [4](references/antipatterns.md#4-sentinel-values-and-contradictory-outcomes), [5](references/antipatterns.md#5-unnecessary-wrappers) |
| Closed alternatives or dispatch | [Type design](references/type-design.md) | [2](references/antipatterns.md#2-long-if-ladders-for-dispatch) |
| Recursive structure | [Type design](references/type-design.md#finite-structural-traversal) | [3](references/antipatterns.md#3-ad-hoc-recursion) |
| Ownership, callbacks, sharing, or performance | [Ownership](references/ownership-performance.md), [callbacks](references/callback-selection.md) | [6](references/antipatterns.md#6-bypassing-ownership-and-safety-diagnostics) |
| IO, resources, cancellation, or concurrency | [Effects](references/effects-concurrency.md), [concurrency recipes](references/concurrency-recipes.md) | [7](references/antipatterns.md#7-manual-or-unbounded-effect-lifecycles) |
| Async service or operation state | [Async programming](references/async-programming.md) | [7](references/antipatterns.md#7-manual-or-unbounded-effect-lifecycles) |
| Compiler rejection | [Compiler repair](references/compiler-repair.md) | Only the section for the affected contract |
| Tests, toolchain, or adoption | [Verification](references/verification.md) | None by default |

The [example catalog](examples/README.md) records commands, coverage, limits, and
the qualified baseline. Examples establish only their stated observations.
