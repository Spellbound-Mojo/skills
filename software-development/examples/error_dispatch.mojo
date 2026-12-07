"""Explicit native dispatch with typed unknown-tag handling."""
from fp.data import Err, Ok, Result
from std.testing import assert_equal


@fieldwise_init
struct RefusalKind(ImplicitlyCopyable, Equatable, Hashable, Writable):
    var value: Int

    comptime MISMATCH = RefusalKind(0)
    comptime ILL_TYPED = RefusalKind(1)
    comptime SIDE_CONDITION = RefusalKind(2)
    comptime SCOPE = RefusalKind(3)
    comptime DECLARATION = RefusalKind(4)
    comptime NAME_CLASH = RefusalKind(5)
    comptime LIMIT = RefusalKind(6)
    comptime CAPACITY = RefusalKind(7)
    comptime STORAGE = RefusalKind(8)
    comptime UNSUPPORTED = RefusalKind(9)


@fieldwise_init
struct ErrorKind(ImplicitlyCopyable, Equatable, Hashable, Writable):
    var value: Int

    comptime MISMATCH = ErrorKind(0)
    comptime ILL_TYPED = ErrorKind(1)
    comptime SIDE_CONDITION = ErrorKind(2)
    comptime SCOPE = ErrorKind(3)
    comptime DECLARATION = ErrorKind(4)
    comptime NAME_CLASH = ErrorKind(5)
    comptime LIMIT = ErrorKind(6)
    comptime CAPACITY = ErrorKind(7)
    comptime STORAGE = ErrorKind(8)
    comptime UNSUPPORTED = ErrorKind(9)


@fieldwise_init
struct Refusal(Copyable):
    var kind: RefusalKind


@fieldwise_init
struct UnknownRefusal(Movable):
    var kind: RefusalKind


def error_kind(error: Refusal) -> Result[ErrorKind, UnknownRefusal]:
    match error.kind:
        case RefusalKind.MISMATCH:
            return Ok(ErrorKind.MISMATCH)
        case RefusalKind.ILL_TYPED:
            return Ok(ErrorKind.ILL_TYPED)
        case RefusalKind.SIDE_CONDITION:
            return Ok(ErrorKind.SIDE_CONDITION)
        case RefusalKind.SCOPE:
            return Ok(ErrorKind.SCOPE)
        case RefusalKind.DECLARATION:
            return Ok(ErrorKind.DECLARATION)
        case RefusalKind.NAME_CLASH:
            return Ok(ErrorKind.NAME_CLASH)
        case RefusalKind.LIMIT:
            return Ok(ErrorKind.LIMIT)
        case RefusalKind.CAPACITY:
            return Ok(ErrorKind.CAPACITY)
        case RefusalKind.STORAGE:
            return Ok(ErrorKind.STORAGE)
        case RefusalKind.UNSUPPORTED:
            return Ok(ErrorKind.UNSUPPORTED)
    return Err(UnknownRefusal(error.kind))


def kind_value(kind: ErrorKind) -> Int:
    return kind.value


def unknown_value(error: UnknownRefusal) -> Int:
    return -1


def main() raises:
    var refusals: List[RefusalKind] = [
        RefusalKind.MISMATCH,
        RefusalKind.ILL_TYPED,
        RefusalKind.SIDE_CONDITION,
        RefusalKind.SCOPE,
        RefusalKind.DECLARATION,
        RefusalKind.NAME_CLASH,
        RefusalKind.LIMIT,
        RefusalKind.CAPACITY,
        RefusalKind.STORAGE,
        RefusalKind.UNSUPPORTED,
    ]
    for refusal in refusals:
        var result = error_kind(Refusal(refusal))
        assert_equal(result^.fold_owned(kind_value, unknown_value), refusal.value)
    var unknown = error_kind(Refusal(RefusalKind(99)))
    assert_equal(unknown^.fold_owned(kind_value, unknown_value), -1)
