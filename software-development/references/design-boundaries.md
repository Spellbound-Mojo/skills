# Design boundaries and deduplication

Apply this guide before adding a function, helper, module, service, or adapter.
Reuse an existing semantic operation when one exists. Deduplicate mechanisms
without merging policies that merely look similar.

## Search before adding a function

```text
BEFORE adding any function:
1. SEARCH the current package, shared project APIs, fp_mojo, and Mojo stdlib.
   Use official Modular skills and API documentation for current names.
2. COMPARE outputs, absence, errors, ownership, effects, ordering,
   short-circuiting, and complexity.
3. IF an existing public operation matches, CALL it.
4. IF only the input or output shape differs, WRITE a small delegating adapter.
5. IF the semantics differ, ADD a separately named operation with its own
   contract and canonical owner.
6. NEVER copy an existing algorithm, import private internals, or add a local
   variant for convenience.
```

Apply this to search, validation, conversion, iteration, folds, error handling,
resource management, scheduling, and other standard mechanisms.

For example, a hand-written first-match loop reinvents `find`:

```mojo
# FORBIDDEN: reimplements the existing search mechanism.
def first_positive(values: List[Int]) -> Optional[Int]:
    for value in values:
        if value > 0:
            return value
    return None
```

Keep the domain predicate separate and call the existing primitive:

```mojo
from fp.iteration import iterated


def positive(value: Int) -> Bool:
    return value > 0


def first_positive(values: List[Int]) -> Optional[Int]:
    return iterated(iter(values)).find(positive)
```

The library owns first-match traversal and short-circuiting; the caller owns the
`positive` policy. Do not add another search function unless its required
contract differs from `find`. See the [lazy iteration recipe](primitive-selection.md#6-lazy-iteration).

## Give each mechanism one canonical owner

Find the existing owner and consumers before adding or generalizing a mechanism.
The owner is normally the most fundamental suitable public abstraction, not the
file currently being edited or a new catch-all utility module.

- Shared semantics must have one implementation.
- Public convenience operations may adapt native signatures, but must delegate
  to the canonical implementation rather than copying its logic.
- Keep domain policy with the domain and generic algorithms with the library.
- Do not duplicate validation, conversion, cleanup, traversal, error mapping, or
  concurrency control across package boundaries.
- Do not import private modules or reproduce private internals to bypass a
  missing public operation. Make a deliberate public API decision instead.
- When replacing duplication, migrate representative callers, check their
  observable behavior, and remove the superseded implementation. Do not leave
  two active paths with a future cleanup obligation.

A wrapper is justified only when it adds a distinct contract, such as a
domain-specific name, a validated input type, or a narrow boundary. A
pass-through wrapper with no such purpose is needless coupling.

## Separate policy, mechanism, and execution

```text
A domain function MUST receive explicit inputs, return typed data, and avoid
IO, clocks, globals, schedulers, and foreign handles.

A generic mechanism MUST come from an existing public primitive; supply domain
policy as a callback rather than open-coding the mechanism.

An adapter MUST convert external types and errors once, delegate domain
decisions, and keep foreign details inside its boundary.

An effect MUST run inside its IO callback. Compose first; interpret at the
application boundary.

A service MUST own only service-lifetime configuration, never per-operation
request, scratch, result, or progress state.
```

A composition boundary wires these operations without reimplementing them.

Use [Railway-Oriented Programming](railway-oriented-programming.md) for typed
failure composition and [effects and concurrency](effects-concurrency.md) for
execution and resource boundaries.

## Keep coupling weak

- Depend on public contracts, not another module's representation or private
  implementation.
- Pass the smallest required typed input or capability. Do not pass an entire
  service, configuration object, or runtime when the function needs one value.
- Keep dependency direction explicit: adapters and execution may depend on
  domain definitions; domain code must not import concrete adapters, foreign
  SDKs, or runtime machinery.
- Do not hide dependencies in mutable globals or reach through object graphs
  such as `service.config.store.connection` to find a collaborator.
- Keep unrelated responsibilities out of god objects and catch-all `utils`
  modules. Extract a shared value or contract to a neutral owner when that
  removes a cycle; do not create a module that everything must depend on.
- Preserve native types, typed errors, ownership, origins, effects, ordering,
  and thread-safety contracts across every boundary. Weakening these guarantees
  to make reuse easier is forbidden.

For service and operation ownership, follow
[practical async programming](async-programming.md#move-each-field-to-its-actual-owner).
For callback boundaries, follow [callback selection](callback-selection.md).

## Deduplicate semantics, not text

Similar lines are not sufficient evidence for extraction. Two validations or
transitions may be identical today but belong to policies that must evolve
independently. Keep them separate when their contracts differ.

Before extracting a shared abstraction, answer:

1. Which exact semantic contract is shared?
2. Which existing component is its canonical owner?
3. Which consumers will delegate to it, and which superseded code will be
   removed?
4. Does the abstraction preserve every error, ownership, origin, effect,
   ordering, and concurrency guarantee?
5. Is the new name and boundary clearer than direct calls to an existing
   primitive?

Do not add boolean mode switches, broad dictionaries of callbacks, erased
payloads, or extra container layers to force unrelated operations into one
function. Prefer direct calls, named domain operations, or a closed sum when the
behaviors are distinct. Avoid [unnecessary wrappers](antipatterns.md#5-unnecessary-wrappers).

Use [verification](verification.md) for migration and behavioral checks.
