:- dynamic gvar/2.
:- discontiguous typeStatement/2.
:- discontiguous typeExp/2.


/* Bonus B: Tuple expressions – must precede the general compound clause
   to avoid the variable-arity conflict that the fType cut would cause. */
typeExp(tup(E1, E2), tuple(T1, T2)) :-
    !,
    typeExp(E1, T1),
    typeExp(E2, T2).
typeExp(tup(E1, E2, E3), tuple(T1, T2, T3)) :-
    !,
    typeExp(E1, T1),
    typeExp(E2, T2),
    typeExp(E3, T3).

/* Compound type-names used as literal values (e.g. the declared type in
   gvLet(x, option(int), some(int))).  Mirrors how atom 'int' has type int. */
typeExp(X, X) :- compound(X), bType(X), !.

/* Bonus A: sum-type constructors that take arguments are handled below
   via fType.  some/ok/error are compound, so they reach this clause. */
typeExp(Fct, T):-
    \+ var(Fct),
    \+ atom(Fct),
    functor(Fct, Fname, _Nargs),
    !,
    Fct =.. [Fname|Args],
    append(Args, [T], FType),
    functionType(Fname, TArgs),
    typeExpList(FType, TArgs).

/* An atom that is a known global variable */
typeExp(Name, T):-
    atom(Name),
    gvar(Name, T),
    \+ is_list(T),
    !.

/* Bonus A: nullary sum-type constructors.
   atom/1 guard in the body is essential: an unbound first argument
   must NOT unify with 'none' — it should fall through to typeExp(T,T). */
typeExp(Name, T) :-
    atom(Name),
    sumCons(Name, T),
    !.

sumCons(none, option(_)).

typeExp(T, T).

typeExpList([], []).
typeExpList([Hin|Tin], [Hout|Tout]):-
    typeExp(Hin, Hout),
    typeExpList(Tin, Tout).


/* typeStatement/2 */

/*(a) Global variable with expression initialisation
       gvLet(v, T, Expr)   ~   let v = Expr
*/
typeStatement(gvLet(Name, T, Code), unit):-
    atom(Name),
    typeExp(Code, T),
    bType(T),
    asserta(gvar(Name, T)).

/*(b) Global function definition
       gfLet(Name, Params, Body)  ~  let Name p1 p2 ... = Body
       The type stored is [T_p1, T_p2, ..., T_ret]
*/
typeStatement(gfLet(Name, Params, Body), unit):-
    atom(Name),
    is_list(Params),
    registerParams(Params, ParamTypes),
    typeCode(Body, RetType),
    retractParams(Params),
    append(ParamTypes, [RetType], FunType),
    asserta(gvar(Name, FunType)).

registerParams([], []).
registerParams([P|Ps], [PT|PTs]) :-
    atom(P),
    asserta(gvar(P, PT)),
    registerParams(Ps, PTs).

retractParams([]).
retractParams([P|Ps]) :-
    retractall(gvar(P, _)),
    retractParams(Ps).

/*(c) Expression as a statement
       exprStat(Expr)  ~  just evaluate Expr; type is the expression type
*/
typeStatement(exprStat(Expr), T):-
    typeExp(Expr, T).

/*(d) If statement (with else)
       ifStat(Cond, Then, Else)  ~  if Cond then ... else ...
       Both branches must unify to the same type.
*/
typeStatement(ifStat(Cond, Then, Else), T):-
    typeExp(Cond, bool),
    typeCode(Then, T),
    typeCode(Else, T).

typeStatement(ifStat(Cond, Then), unit):-
    typeExp(Cond, bool),
    typeCode(Then, _T).

/* (e) "let ... in" for local variables
       letIn(Name, T, Expr, Body)  ~  let Name = Expr in Body
       Binding is local and retracted after body is typed.
*/
typeStatement(letIn(Name, T, Expr, Body), TBody):-
    atom(Name),
    typeExp(Expr, T),
    bType(T),
    asserta(gvar(Name, T)),
    typeCode(Body, TBody),
    retract(gvar(Name, T)).

/*(f) For loop
       forStat(Var, Start, End, Body)
         ~  for Var = Start to End do Body done
       Start/End must be int; loop var is int; result is unit.
*/
typeStatement(forStat(Var, Start, End, Body), unit):-
    atom(Var),
    typeExp(Start, int),
    typeExp(End, int),
    asserta(gvar(Var, int)),
    typeCode(Body, _T),
    retract(gvar(Var, int)).

/*(g) Code block
       block(Stmts)  ~  begin Stmts end
*/
typeStatement(block(Stmts), T):-
    is_list(Stmts),
    typeCode(Stmts, T).

/*Return statement
       ret(Expr)  ~  return Expr
*/
typeStatement(ret(Expr), T):-
    typeExp(Expr, T).

/* Bonus C: Tuple unpacking
       letTup([a,b], Expr, Body)  ~  let (a,b) = Expr in Body
*/
typeStatement(letTup([N1, N2], Expr, Body), TBody) :-
    atom(N1), atom(N2),
    typeExp(Expr, tuple(T1, T2)),
    bType(T1), bType(T2),
    asserta(gvar(N1, T1)),
    asserta(gvar(N2, T2)),
    typeCode(Body, TBody),
    retract(gvar(N1, T1)),
    retract(gvar(N2, T2)).

typeStatement(letTup([N1, N2, N3], Expr, Body), TBody) :-
    atom(N1), atom(N2), atom(N3),
    typeExp(Expr, tuple(T1, T2, T3)),
    bType(T1), bType(T2), bType(T3),
    asserta(gvar(N1, T1)),
    asserta(gvar(N2, T2)),
    asserta(gvar(N3, T3)),
    typeCode(Body, TBody),
    retract(gvar(N1, T1)),
    retract(gvar(N2, T2)),
    retract(gvar(N3, T3)).

/* Bonus D: Match statement
       matchStat(Expr, [case(Pattern, Body), ...])
       All branches must infer the same type.
       Supported patterns: none, some(V), ok(V), error(V), wildcard
*/
typeStatement(matchStat(Expr, Cases), T) :-
    typeExp(Expr, ET),
    typeCases(Cases, ET, T).

typeCases([case(Pat, Body)], ET, T) :-
    typeMatchCase(Pat, ET, Body, T).
typeCases([case(Pat, Body)|Rest], ET, T) :-
    typeMatchCase(Pat, ET, Body, T),
    typeCases(Rest, ET, T).

typeMatchCase(none, option(_), Body, T) :-
    typeCode(Body, T).
typeMatchCase(some(V), option(T1), Body, T) :-
    atom(V),
    asserta(gvar(V, T1)),
    typeCode(Body, T),
    retract(gvar(V, T1)).
typeMatchCase(ok(V), result(T1, _), Body, T) :-
    atom(V),
    asserta(gvar(V, T1)),
    typeCode(Body, T),
    retract(gvar(V, T1)).
typeMatchCase(error(V), result(_, T1), Body, T) :-
    atom(V),
    asserta(gvar(V, T1)),
    typeCode(Body, T),
    retract(gvar(V, T1)).
typeMatchCase(wildcard, _, Body, T) :-
    typeCode(Body, T).


/* typeCode/2  -  sequence of statements; type = last stmt */
typeCode([S], T)    :- typeStatement(S, T).
typeCode([S,S2|Rest], T) :-
    typeStatement(S, _),
    typeCode([S2|Rest], T).


/* infer/2  -  top-level entry point*/
infer(Code, T) :-
    is_list(Code),
    deleteGVars(),
    typeCode(Code, T).


/* Basic types*/
bType(int).
bType(float).
bType(string).
bType(bool).
bType(unit).
bType([H])    :- bType(H).
bType([H|T])  :- bType(H), bType(T).

/* Bonus A: sum types */
bType(option(T))         :- bType(T).
bType(result(T, E))      :- bType(T), bType(E).

/* Bonus B: tuple types */
bType(tuple(T1, T2))     :- bType(T1), bType(T2).
bType(tuple(T1, T2, T3)) :- bType(T1), bType(T2), bType(T3).


/* Global variable store management */
deleteGVars() :-
    retractall(gvar(_,_)).


/* Built-in function types fType(Name, [ArgType1, ..., ArgTypeN, ReturnType])*/

% Integer arithmetic
fType(iplus,  [int, int, int]).
fType(iminus, [int, int, int]).
fType(itimes, [int, int, int]).
fType(idiv,   [int, int, int]).
fType(imod,   [int, int, int]).
fType(ineg,   [int, int]).

% Float arithmetic
fType(fplus,  [float, float, float]).
fType(fminus, [float, float, float]).
fType(ftimes, [float, float, float]).
fType(fdiv,   [float, float, float]).
fType(fneg,   [float, float]).

% Conversions
fType(fToInt,     [float, int]).
fType(iToFloat,   [int,   float]).
fType(intToStr,   [int,   string]).
fType(floatToStr, [float, string]).
fType(strToInt,   [string, int]).

% Integer comparisons -> bool
fType(iEqual,   [int, int, bool]).
fType(iLess,    [int, int, bool]).
fType(iGreater, [int, int, bool]).
fType(iLeq,     [int, int, bool]).
fType(iGeq,     [int, int, bool]).

% Float comparisons -> bool
fType(fEqual,   [float, float, bool]).
fType(fLess,    [float, float, bool]).
fType(fGreater, [float, float, bool]).

% Boolean operations
fType(bAnd, [bool, bool, bool]).
fType(bOr,  [bool, bool, bool]).
fType(bNot, [bool, bool]).

% String operations
fType(strConcat, [string, string, string]).
fType(strLen,    [string, int]).

% I/O
fType(print,    [_X, unit]).
fType(printInt, [int, unit]).
fType(printStr, [string, unit]).
fType(readInt,  [int]).

% Bonus A: sum-type constructors
fType(some,  [T, option(T)]).
fType(ok,    [T, result(T, _E)]).
fType(error, [E, result(_T, E)]).


/* functionType/2  -  resolve a function name to its type list*/

functionType(Name, Args):-
    gvar(Name, Args),
    is_list(Args).

functionType(Name, Args) :-
    fType(Name, Args), !.

