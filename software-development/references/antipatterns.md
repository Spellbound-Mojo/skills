# Forbidden antipatterns

These are review blockers. Read only the sections routed by `SKILL.md`. Snippets
are fragments; use the linked executable examples for complete code.

## 1. Stringly typed errors

**Forbidden:** `Error("...")`, `Result[T, String]`, string error codes, or
`String(error)` as a propagated expected failure.

```mojo
# FORBIDDEN
def validate_capacity(value: Int) raises -> Int:
    if value <= 0:
        raise Error("invalid capacity")
    return value
```

```text
FOR an expected domain failure:
- RETURN Result[T, E].
- ENCODE the failure as a struct or closed sum.
- PRESERVE fields needed by callers.
- FORMAT strings only at a presentation boundary.
- AT a native exception boundary, use raises TypedError.
```

```mojo
from fp.data import Err, Ok, Result


@fieldwise_init
struct InvalidCapacity(Movable):
    var supplied: Int


def validate_capacity(value: Int) -> Result[Int, InvalidCapacity]:
    if value <= 0:
        return Err(InvalidCapacity(value))
    return Ok(value)
```

Follow [Railway-Oriented Programming](railway-oriented-programming.md) and the
[executable Result example](../examples/railway_oriented_programming.mojo).

## 2. Long `if` ladders for dispatch

**Forbidden:** repeated comparisons that overwrite a default or silently map an
unmatched variant to `INTERNAL` or another fallback.

```mojo
# FORBIDDEN
self.kind = ErrorKind.INTERNAL
if error.kind == RefusalKind.MISMATCH:
    self.kind = ErrorKind.MISMATCH
if error.kind == RefusalKind.ILL_TYPED:
    self.kind = ErrorKind.ILL_TYPED
self.message = String(error)
```

Choose by subject:

| Subject | Required implementation |
|---|---|
| Native enum or tag | Plain `match`; one explicit arm per variant |
| Supported `Choice` | `fp.match`; every constructor |
| Open membership | `Set` |
| Open key/value association | `Dict`; handle a missing key explicitly |

```mojo
def error_kind(error: Refusal) -> Result[ErrorKind, UnknownRefusal]:
    match error.kind:
        case RefusalKind.MISMATCH:
            return Ok(ErrorKind.MISMATCH)
        case RefusalKind.ILL_TYPED:
            return Ok(ErrorKind.ILL_TYPED)
        # Continue with one explicit arm per remaining variant.
    return Err(UnknownRefusal(error.kind))
```

Plain `match` does not prove coverage. The typed `Err` handles an unknown runtime
tag as an integrity failure. See the [complete executable dispatch](../examples/error_dispatch.mojo).

For a supported `Choice`, use compile-time-checked `fp.match`:

```mojo
def status_value(status: Choice[Status]) -> Int:
    return fp.match(status, waiting_value, ready_value)
```

Avoid wildcards unless the same behavior is deliberately correct for all future
variants. See [exhaustive elimination](type-design.md#exhaustive-elimination)
and the [matching example](../examples/types_and_traversal.mojo).

```mojo
from std.collections import Dict, Set

var retryable = Set[ErrorKind](ErrorKind.LIMIT, ErrorKind.CAPACITY)
if error.kind in retryable:
    schedule_retry()

var capacities = {"small": 16, "large": 128}
var maybe_capacity = capacities.get(name)
if maybe_capacity:
    return Ok(maybe_capacity.value())
return Err(UnknownCapacity(name))
```

Do not replace required dispatch with a dictionary plus a default. These forms
use the current [Set](https://docs.modular.com/mojo/std/collections/set/Set/)
and [Dict](https://docs.modular.com/mojo/std/collections/dict/Dict/) APIs.

## 3. Ad hoc recursion

**Forbidden:** direct or indirect recursion outside `fp_mojo`'s recursion
primitives, including recursion hidden in helpers or callbacks.

```mojo
# FORBIDDEN: native stack growth and caller-managed progress.
def sum_at(values: List[Int], index: Int) -> Int:
    if index == len(values):
        return 0
    return values[index] + sum_at(values, index + 1)
```

```text
IF a function calls itself outside fp_mojo, STOP.
- Linear sequence → ordinary iteration or an existing fold.
- Supported Node[F] → fp.match or an fp_mojo structural fold.
- Cyclic graph → explicit work list + visited set + work bound.
- Unfolding or fixpoint → existing primitive with a stated progress rule.
```

```mojo
def total(tree: TreeNode) -> Int:
    return fp.match(tree, leaf_total, branch_total)
```

The matching engine owns the explicit work stack; recursive fields arrive as
computed results. See the [executable traversal](../examples/types_and_traversal.mojo)
and [traversal guarantees](type-design.md#finite-structural-traversal).

## 4. Sentinel values and contradictory outcomes

**Forbidden:** `-1` for absence, `None` for failure, `Ok(default)` after an
error, or status plus value/error fields that permit contradictory states.

```mojo
# FORBIDDEN: found=false can coexist with a value and an error.
struct LookupOutcome:
    var found: Bool
    var value: Optional[Int]
    var error: String
```

Use `Optional` for absence, `Result` for typed failure, and a closed sum when
success, absence, cancellation, and failure differ. Handle carriers explicitly.
See [type design](type-design.md).

## 5. Unnecessary wrappers

**Forbidden:** a wrapper that represents no distinct semantic state. In
particular, do not return `Ok(None)` when absence is a failure; return typed
`Err` and remove the redundant `Optional`.

```mojo
# FORBIDDEN when empty input is a parse failure.
comptime Parsed = Result[Optional[List[Int]], ParseError]

# CORRECT
comptime Parsed = Result[List[Int], ParseError]
```

Select the smallest outcome type:

| Required outcomes | Type |
|---|---|
| Absence without failure | `Optional[T]` |
| Value or typed failure; absence is failure | `Result[T, E]` |
| Failure or successful absence | `Result[Optional[T], E]` |
| Distinct success, absence, cancellation, and failure | Domain-specific closed sum |

Remove redundant `Optional[Optional[T]]`. Use `flat_map` rather than returning
`Result[Result[T, E], E]` when both layers share an error channel. Retain nested
wrappers when layers represent different outcomes or error families, and document
that distinction. Follow [Railway-Oriented Programming](railway-oriented-programming.md).

## 6. Bypassing ownership and safety diagnostics

**Forbidden:** adding `Copyable`, copying a unique capability, erasing origins,
casting through addresses, or asserting thread transferability to silence the
compiler.

```mojo
# FORBIDDEN
worker(token.copy())
use(token)

# CORRECT: transfer to the sole consumer.
worker(token^)
```

Fix the ownership or borrowing contract. Isolate and document narrow justified
FFI workarounds; never call them compiler-proven safety. Follow [ownership](ownership-performance.md)
and [worker safety](effects-concurrency.md#bound-and-own-concurrent-work).

## 7. Manual or unbounded effect lifecycles

| Forbidden | Required |
|---|---|
| Effect while constructing IO | Put it inside the IO callback. |
| Hand-written acquire/use/release | Use `Resource`; preserve body and cleanup errors. |
| Detached or unowned work | Use a structured scope that joins, cancels, and drains children. |
| Unbounded jobs or retained input | Bound active work and queued input separately. |
| Interpreter in every combinator or loop | Compose first; interpret at the named boundary. |

Dropping a fiber handle is not cancellation. Follow [execution recipes](primitive-selection.md)
and [effects and concurrency](effects-concurrency.md); adapt the runnable
[resource](../examples/synchronous_effects.mojo) and [bounded-work](../examples/structured_concurrency.mojo)
examples.
