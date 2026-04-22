:- begin_tests(typeInf).
:- include(typeInf).

% iplus infers int
test(typeExp_iplus) :-
    typeExp(iplus(int,int), int).

% iplus does NOT return float
test(typeExp_iplus_F, [fail]) :-
    typeExp(iplus(int, int), float).

% iplus result unifies to int
test(typeExp_iplus_T, [true(T == int)]) :-
    typeExp(iplus(int, int), T).

% fplus infers float
test(typeExp_fplus, [true(T == float)]) :-
    typeExp(fplus(float, float), T).

% fToInt converts float->int
test(typeExp_fToInt, [true(T == int)]) :-
    typeExp(fToInt(float), T).

% iToFloat converts int->float
test(typeExp_iToFloat, [true(T == float)]) :-
    typeExp(iToFloat(int), T).

% print returns unit
test(typeExp_print, [true(T == unit)]) :-
    typeExp(print(int), T).

% iLess returns bool
test(typeExp_iLess, [true(T == bool)]) :-
    typeExp(iLess(int,int), T).

% bAnd returns bool
test(typeExp_bAnd, [true(T == bool)]) :-
    typeExp(bAnd(bool, bool), T).

% strConcat returns string
test(typeExp_strConcat, [true(T == string)]) :-
    typeExp(strConcat(string, string), T).

% strLen returns int
test(typeExp_strLen, [true(T == int)]) :-
    typeExp(strLen(string), T).


% gvLet stores int global variable
test(typeStatement_gvar, [nondet, true(T == int)]) :-
    deleteGVars(),
    typeStatement(gvLet(v, T, iplus(X, Y)), unit),
    assertion(X == int), assertion(Y == int),
    gvar(v, int).

% gvLet stores float global variable
test(typeStatement_gvar_float, [nondet, true(T == float)]) :-
    deleteGVars(),
    typeStatement(gvLet(fv, T, fplus(float, float)), unit),
    assertion(T == float),
    gvar(fv, float).

% exprStat infers type of expression
test(typeStatement_exprStat, [true(T == int)]) :-
    deleteGVars(),
    typeStatement(exprStat(iplus(int, int)), T).

% ret statement infers return type
test(typeStatement_ret, [true(T == float)]) :-
    typeStatement(ret(float), T).

% block statement infers last type
test(typeStatement_block, [nondet, true(T == int)]) :-
    deleteGVars(),
    typeStatement(block([gvLet(x, int, int), ret(int)]), T).


% 1. Single global variable definition returns unit
test(infer_gvLet_unit, [nondet, true(T == unit)]) :-
    infer([gvLet(x, _TX, int)], T).

% 2. Global variable type is inferred as int
test(infer_gvLet_int, [nondet]) :-
    infer([gvLet(x, TX, int)], unit),
    assertion(TX == int),
    gvar(x, int).

% 3. Global variable type inferred as float
test(infer_gvLet_float, [nondet]) :-
    infer([gvLet(f, TF, float)], unit),
    assertion(TF == float),
    gvar(f, float).

% 4. Global variable type inferred as string
test(infer_gvLet_string, [nondet]) :-
    infer([gvLet(s, TS, string)], unit),
    assertion(TS == string),
    gvar(s, string).

% 5. Expression statement: iplus(int,int) -> int
test(infer_exprStat_iplus, [nondet, true(T == int)]) :-
    infer([exprStat(iplus(int, int))], T).

% 6. Expression statement: fplus -> float
test(infer_exprStat_fplus, [nondet, true(T == float)]) :-
    infer([exprStat(fplus(float, float))], T).

% 7. Global variable from iplus expression
test(infer_gvar_from_iplus, [nondet]) :-
    infer([gvLet(v, T, iplus(X, Y))], unit),
    assertion(T==int), assertion(X==int), assertion(Y==int),
    gvar(v, int).

% 8. Two global variables; last statement is unit
test(infer_two_gvars, [nondet]) :-
    infer([gvLet(a, TA, int), gvLet(b, TB, float)], unit),
    assertion(TA == int), assertion(TB == float).

% 9. Define variable then use it in expression
test(infer_use_gvar, [nondet, true(T == int)]) :-
    infer([gvLet(n, int, int), exprStat(iplus(n, int))], T).

% 10. Global function definition returns unit
test(infer_gfLet_unit, [nondet, true(T == unit)]) :-
    infer([gfLet(add, [x, y], [ret(iplus(x, y))])], T).

% 11. Global function defined and called
test(infer_gfLet_call, [nondet]) :-
    infer([
        gfLet(double, [x], [ret(iplus(x, x))]),
        exprStat(double(int))
    ], T),
    assertion(T == int).

% 12. If statement with matching branch types -> int
test(infer_ifStat, [nondet, true(T == int)]) :-
    infer([ifStat(bool, [ret(int)], [ret(int)])], T).

% 13. If statement without else -> unit
test(infer_ifStat_no_else, [nondet, true(T == unit)]) :-
    infer([ifStat(bool, [exprStat(print(int))])], T).

% 14. If statement: condition must be bool (fail for int)
test(infer_ifStat_fail, [fail]) :-
    infer([ifStat(int, [ret(int)], [ret(int)])], _T).

% 15. letIn: local variable then use it
test(infer_letIn, [nondet, true(T == int)]) :-
    infer([letIn(z, int, int, [exprStat(iplus(z, int))])], T).

% 16. letIn: local variable type is float
test(infer_letIn_float, [nondet, true(T == float)]) :-
    infer([letIn(fv, float, float, [ret(fv)])], T).

% 17. letIn: wrong type fails
test(infer_letIn_fail, [fail]) :-
    infer([letIn(z, float, int, [ret(z)])], _T).

% 18. For loop returns unit
test(infer_forStat_unit, [nondet, true(T == unit)]) :-
    infer([forStat(i, int, int, [exprStat(print(i))])], T).

% 19. For loop fails if bounds are not int
test(infer_forStat_fail, [fail]) :-
    infer([forStat(i, float, float, [exprStat(print(i))])], _T).

% 20. Block statement inside infer
test(infer_block, [nondet, true(T == int)]) :-
    infer([block([exprStat(iplus(int, int)), ret(int)])], T).

% 21. Chained arithmetic: iplus of iplus
test(infer_nested_iplus, [nondet, true(T == int)]) :-
    infer([exprStat(iplus(iplus(int, int), int))], T).

% 22. Mixed: define var, use in if condition comparison
test(infer_gvar_in_if, [nondet, true(T == int)]) :-
    infer([
        gvLet(n, int, int),
        ifStat(iLess(n, int), [ret(int)], [ret(int)])
    ], T).

% 23. String concatenation statement
test(infer_strConcat, [nondet, true(T == string)]) :-
    infer([exprStat(strConcat(string, string))], T).

% 24. Boolean operation
test(infer_bAnd, [nondet, true(T == bool)]) :-
    infer([exprStat(bAnd(bool, bool))], T).

% 25. Return of iToFloat conversion
test(infer_iToFloat_ret, [nondet, true(T == float)]) :-
    infer([ret(iToFloat(int))], T).

% 26. Multi-step: int var -> float via iToFloat
test(infer_int_to_float_gvar, [nondet]) :-
    infer([
        gvLet(n, int, int),
        gvLet(f, float, iToFloat(n)),
        ret(f)
    ], T),
    assertion(T == float).

% 27. Mock user-defined function call
test(mockedFct, [nondet]) :-
    deleteGVars(),
    asserta(gvar(my_fct, [int, float])),
    typeExp(my_fct(X), T),
    assertion(X == int), assertion(T == float).

% 28. Two-arg mock function
test(mockedFct2, [nondet]) :-
    deleteGVars(),
    asserta(gvar(my_add, [int, int, int])),
    typeExp(my_add(int, int), T),
    assertion(T == int).

% 29. Two functions sharing param name x — param must not leak between defs
test(infer_gfLet_param_no_leak, [nondet]) :-
    infer([
        gfLet(sq,  [x], [ret(itimes(x, x))]),
        gfLet(neg, [x], [ret(ineg(x))]),
        exprStat(sq(int))
    ], T),
    assertion(T == int).

% === Bonus A: Sum types ===

% 30. none has type option(_)
test(bonus_none_type, [true(T = option(_))]) :-
    typeExp(none, T).

% 31. some(int) has type option(int)
test(bonus_some_int, [true(T == option(int))]) :-
    typeExp(some(int), T).

% 32. some(float) has type option(float)
test(bonus_some_float, [true(T == option(float))]) :-
    typeExp(some(float), T).

% 33. ok(int) has type result(int, _)
test(bonus_ok_type, [nondet]) :-
    typeExp(ok(int), T),
    T = result(int, _).

% 34. error(string) has type result(_, string)
test(bonus_error_type, [nondet]) :-
    typeExp(error(string), T),
    T = result(_, string).

% 35. infer: expression returning some(int) -> option(int)
test(infer_some_expr, [nondet, true(T == option(int))]) :-
    infer([exprStat(some(int))], T).

% 36. infer: match on option(int) returning int
test(infer_match_option, [nondet, true(T == int)]) :-
    infer([matchStat(some(int),
        [ case(some(v), [ret(v)])
        , case(none,    [ret(int)])
        ])], T).

% 37. infer: match branches must agree in type (fail: int vs float)
test(infer_match_branch_mismatch, [fail]) :-
    infer([matchStat(some(int),
        [ case(some(v), [ret(v)])
        , case(none,    [ret(float)])
        ])], _T).

% 38. infer: match on result type
test(infer_match_result, [nondet, true(T == int)]) :-
    infer([matchStat(ok(int),
        [ case(ok(v),    [ret(v)])
        , case(error(e), [ret(int)])
        ])], T).

% 39. infer: wildcard match arm
test(infer_match_wildcard, [nondet, true(T == int)]) :-
    infer([matchStat(some(int),
        [ case(some(v), [ret(v)])
        , case(wildcard, [ret(int)])
        ])], T).

% 40. match: condition must match declared sum type (fail: int is not option)
test(infer_match_wrong_type, [fail]) :-
    infer([matchStat(int,
        [ case(some(v), [ret(v)])
        ])], _T).

% === Bonus B: Tuple types ===

% 41. tup(int, float) has type tuple(int, float)
test(bonus_tup2_type, [true(T == tuple(int, float))]) :-
    typeExp(tup(int, float), T).

% 42. tup(int, float, bool) has type tuple(int, float, bool)
test(bonus_tup3_type, [true(T == tuple(int, float, bool))]) :-
    typeExp(tup(int, float, bool), T).

% 43. infer: expression returning a 2-tuple
test(infer_tup2_expr, [nondet, true(T == tuple(int, string))]) :-
    infer([exprStat(tup(int, string))], T).

% 44. infer: expression returning a 3-tuple
test(infer_tup3_expr, [nondet, true(T == tuple(bool, float, int))]) :-
    infer([exprStat(tup(bool, float, int))], T).

% 45. tuple components are type-checked (fail: iplus needs int not float)
test(infer_tup_fail, [fail]) :-
    infer([exprStat(tup(iplus(float, float), int))], _T).

% === Bonus C: Tuple unpacking ===

% 46. letTup extracts first element
test(infer_letTup2_fst, [nondet, true(T == int)]) :-
    infer([letTup([a, b], tup(int, float), [ret(a)])], T).

% 47. letTup extracts second element
test(infer_letTup2_snd, [nondet, true(T == float)]) :-
    infer([letTup([a, b], tup(int, float), [ret(b)])], T).

% 48. letTup unpacks 3-tuple
test(infer_letTup3, [nondet, true(T == bool)]) :-
    infer([letTup([a, b, c], tup(int, float, bool), [ret(c)])], T).

% 49. letTup: type mismatch fails (tup(int,float) cannot give tuple(int,int))
test(infer_letTup_fail, [fail]) :-
    infer([letTup([a, b], tup(int, float),
        [exprStat(iplus(a, b))])], _T).

% 50. letTup: variables are local (not visible after body)
test(infer_letTup_scope, [nondet]) :-
    infer([letTup([p, q], tup(int, float), [ret(p)]),
           exprStat(print(int))], T),
    assertion(T == unit).

% === Bonus D: Match statements (additional) ===

% 51. match: bound variable used in body with arithmetic
test(infer_match_use_bound, [nondet, true(T == int)]) :-
    infer([matchStat(some(int),
        [ case(some(n), [ret(iplus(n, int))])
        , case(none,    [ret(int)])
        ])], T).

% 52. infer: gvLet of option type
test(infer_gvLet_option, [nondet]) :-
    infer([gvLet(mx, option(int), some(int))], T),
    assertion(T == unit).

:- end_tests(typeInf).
