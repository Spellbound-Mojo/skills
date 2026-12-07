# Railway-Oriented Programming with Result

```text
FOR expected validation or domain rejection:
- RETURN Result[T, E].
- CHECK preconditions before the protected operation.
- RETURN Ok only after establishing those preconditions.
- RETURN a typed Err with enough structured information for callers.
- HANDLE the carrier at the boundary or return it to the caller.
- NEVER use assertions, unchecked unwraps, sentinels, or success-shaped defaults
  for expected invalid input.
- NEVER discard an error by converting it to Optional or ignoring it.
```

`Ok` continues along the success track. `Err` switches to the failure track and
skips success-only stages until explicit recovery or handling. Use a closed error
sum when reasons need different handling; format messages only for presentation.

## Compose the success and failure tracks

Use the existing `Result` methods; do not repeatedly extract and rewrap:

| Operation | Role and contract |
|---|---|
| `ensure(predicate, make_error)` | Check an `Ok` payload by borrowing it. Keep it on acceptance; construct an error only on rejection. An existing `Err` skips both callbacks. |
| `flat_map(next)` | Move a success into a dependent computation returning another `Result` with the same stored error type. An `Err` skips the callback. |
| `map(transform)` | Move a success into a value transformation. An `Err` passes through unchanged. Prefer a pure, non-raising transformation in the functional core. |
| `map_err(transform_error)` | Deliberately translate the stored error at an abstraction boundary without changing success. Preserve information needed by callers. |
| `or_else(recover)` | Attempt explicitly justified recovery from a stored error. Retain failures that the recovery policy does not handle. |

Order dependent checks to stop at the first failure. For independent checks where
all errors are useful, choose the library's error-accumulating validation
combinators explicitly. Error accumulation and concurrent execution are separate
choices; a Result validation combinator need not schedule any threads.

Pass an error factory to `ensure`; do not compute expensive diagnostics eagerly
before the guard. Callback invocation may be conditional while argument and
capture construction is still eager. Likewise, put dependent work inside the
callback, not in a value computed before the chain starts.

Native callback errors and stored `Err` values are separate channels in this
nightly API. Raising from a callback propagates that native error; `ensure`,
`map_err` and `or_else` do not automatically convert or recover it as a stored
error. Adapt a raising API explicitly at the boundary when the library contract
requires a `Result`. Do not stringify or catch every failure indiscriminately.

`ensure` keeps the original success type. For invariants that must survive across
API boundaries, follow [validated type construction](type-design.md).
A Result chain is eager; short-circuiting does not undo earlier effects. Apply
the [effect lifecycle rules](effects-concurrency.md) when a guard observes or
protects external state.

## Chain linear stages

```text
- FOR linear transformations or dependent validations, CHAIN Result methods.
- USE fp.functions.pipeline only for selected container operations or deliberate
  whole-value stages.
- NAME each small stage; put long chains on separate lines in execution order.
- CONSUME owned input explicitly: result^.ensure(...).flat_map(...) or
  pipeline(value^).
- BREAK into named values at branching, resource, commit, concurrency, or
  debugging boundaries.
- DO NOT add custom fluent wrappers, copies, extra collections, repeated get(),
  hidden logging, or interpreter calls merely to preserve a chain.
```

In a Result pipeline, `.map` and `.flat_map` operate on success. `.then` receives
the entire carrier, including `Err`; use it only for deliberate whole-carrier
handling or a container-family change. Finish with `.get()` when the caller needs
the carrier, or handle it explicitly at the boundary. `.get()` does not defer or
rerun an eager pipeline. An IO chain instead builds a program for its interpreter.

Move-only payloads must work without adding `Copyable`. Eager collection chains
may allocate intermediates; use documented lazy iteration or consuming folds
when that avoids movement.

The [executable example](../examples/railway_oriented_programming.mojo) checks accepted input,
rejection at two stages, exact stored-error preservation, skipped callbacks and
lazy error construction. It also demonstrates selective recovery, error mapping,
whole-carrier `.then` and native-error propagation. The contracts come from upstream
[Result operations](https://github.com/Spellbound-Mojo/fp_mojo/blob/7d9465af1b4df96a4a3244c955605d01a63a7de5/docs/content/tutorial/results.md)
and [pipelines](https://github.com/Spellbound-Mojo/fp_mojo/blob/7d9465af1b4df96a4a3244c955605d01a63a7de5/docs/content/tutorial/pipelines.md).
