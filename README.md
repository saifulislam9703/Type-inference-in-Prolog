# Type Inference in SWI-Prolog

Implementation of a type inference algorithm in SWI-Prolog, modeled after OCaml's type system using unification.

## Files

| File | Purpose |
|---|---|
| `typeInf.pl` | Core type inference engine |
| `typeInf.plt` | Unit tests (68 tests total) |

## How to Run

```prolog
% Run all tests
?- consult("typeInf.plt"), run_tests().

% Run a single test
?- consult("typeInf.plt"), run_tests(typeInf:test_name).

% Interactive queries
?- [typeInf].
?- infer([gvLet(x, _, int), exprStat(iplus(x, int))], T).
```

## Representation Convention

Constants are replaced by their type names since only types matter:

| OCaml | Prolog representation |
|---|---|
| `let x = 3` | `gvLet(x, T, int)` |
| `let f x = x + 1` | `gfLet(f, [x], [ret(iplus(x, int))])` |
| `if a < b then ...` | `ifStat(iLess(a, b), [...], [...])` |

## Implemented Features

### Base Assignment

| Statement | Syntax | Description |
|---|---|---|
| Global variable | `gvLet(name, T, Expr)` | `let x = expr` |
| Global function | `gfLet(name, [params], Body)` | `let f x y = body` |
| Expression statement | `exprStat(Expr)` | Expression as a statement |
| If with else | `ifStat(Cond, Then, Else)` | Both branches must match types |
| If without else | `ifStat(Cond, Then)` | Returns `unit` |
| Local variable | `letIn(name, T, Expr, Body)` | `let x = expr in body` |
| For loop | `forStat(var, Start, End, Body)` | Loop variable is `int`; returns `unit` |
| Code block | `block([Stmts])` | Sequence; type of last statement |
| Return | `ret(Expr)` | Explicit return |

### Built-in Functions (19 total)

- **Integer arithmetic:** `iplus`, `iminus`, `itimes`, `idiv`, `imod`, `ineg`
- **Float arithmetic:** `fplus`, `fminus`, `ftimes`, `fdiv`, `fneg`
- **Comparisons:** `iEqual`, `iLess`, `iGreater`, `iLeq`, `iGeq`, `fEqual`, `fLess`, `fGreater`
- **Boolean:** `bAnd`, `bOr`, `bNot`
- **String:** `strConcat`, `strLen`
- **Conversions:** `fToInt`, `iToFloat`, `intToStr`, `floatToStr`, `strToInt`
- **I/O:** `print`, `printInt`, `printStr`, `readInt`

### Bonus A — Sum Types

Types `option(T)` and `result(T, E)` with constructors:

| Constructor | Type |
|---|---|
| `none` | `option(T)` |
| `some(E)` | `option(T)` where `E : T` |
| `ok(E)` | `result(T, E)` where `E : T` |
| `error(E)` | `result(T, E)` where `E : E` |

### Bonus B — Tuple Types

2-tuples and 3-tuples:

```prolog
?- typeExp(tup(int, float), T).       % T = tuple(int, float)
?- typeExp(tup(bool, int, float), T). % T = tuple(bool, int, float)
```

### Bonus C — Tuple Unpacking

```prolog
letTup([a, b], tup(int, float), Body)    % let (a, b) = (int, float) in body
letTup([a, b, c], tup(int, float, bool), Body)
```

Variables are local to the body and retracted after.

### Bonus D — Match Statements

```prolog
matchStat(Expr, [
    case(some(v), Body1),   % binds v in Body1
    case(none,    Body2),
    case(ok(v),   Body3),   % binds v in Body3
    case(error(e),Body4),   % binds e in Body4
    case(wildcard, Body5)
])
```

All branches must infer the same type. Bound variables are local to their branch.

## Test Coverage (68 tests)

| Category | Tests | Count |
|---|---|---|
| `typeExp` / `typeStatement` primitives | 1–16 | 16 |
| `infer` — base statements | 17–29 | 13 |
| Bonus A — Sum types | 30–40, 51–52 | 13 |
| Bonus B — Tuple types | 41–45 | 5 |
| Bonus C — Tuple unpacking | 46–50 | 5 |
| Bonus D — Match statements | 36–40, 51 | (overlap above) |
| **Total** | | **68** |

Includes both positive tests (expected type) and negative tests (`[fail]`) verifying that type errors are correctly rejected.

## Key Design Notes

- Parameter gvars from `gfLet` are retracted after the body is typed, preventing name leakage between function definitions.
- Compound type names (`option(int)`, `tuple(int, float)`) act as their own type literals, consistent with how `int` and `float` do.
- The `none` constructor uses an `atom/1` body guard to prevent an unbound return-type variable from accidentally unifying with `none` during type propagation.
