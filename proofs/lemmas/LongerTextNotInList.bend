# a text longer than all of a list's together is not in the list
import Base
import ./BoolCharStringFacts.bend as M1

def len.succ(
  a: Nat,
  b: Nat
) -> {Nat.add(a, 1n+b) == 1n+Nat.add(a, b) : Nat}:
  match a:
    case 0n:
      {==}
    case 1n+p:
      Equal.cong(Nat, Nat, n => 1n+n, Nat.add(p, 1n+b), 1n+Nat.add(p, b),
        len.succ(p, b))

def len.assoc(
  a: Nat,
  b: Nat,
  c: Nat
) -> {Nat.add(a, Nat.add(b, c)) == Nat.add(Nat.add(a, b), c) : Nat}:
  match a:
    case 0n:
      {==}
    case 1n+p:
      Equal.cong(Nat, Nat, n => 1n+n, Nat.add(p, Nat.add(b, c)),
        Nat.add(Nat.add(p, b), c), len.assoc(p, b, c))

# two texts put together have the length of both
def len.append(
  a: String,
  b: String
) -> {String.length(a ++ b) == Nat.add(String.length(a), String.length(b)) : Nat}:
  match a:
    case SNil{}:
      {==}
    case SCon{h, +t}:
      Equal.cong(Nat, Nat, n => 1n+n, String.length(t ++ b),
        Nat.add(String.length(t), String.length(b)), len.append(t, b))

def nat.pred(n: Nat) -> Nat:
  match n:
    case 0n:
      0n
    case 1n+p:
      p

def nat.zero(n: Nat) -> Bool:
  match n:
    case 0n:
      False{}
    case 1n+p:
      True{}

# no number is itself and one more
def len.gap(
  +n: Nat,
  +j: Nat,
  +m: Nat,
  e: {n == 1n+Nat.add(j, Nat.add(n, m)) : Nat}
) -> Empty:
  match n:
    case 0n:
      M1.bit.clash(Equal.cong(Nat, Bool, x => nat.zero(x), 0n,
        1n+Nat.add(j, m), e))
    case 1n+p:
      len.gap(p, j, m, Equal.trans(Nat, p, Nat.add(j, 1n+Nat.add(p, m)),
        1n+Nat.add(j, Nat.add(p, m)), Equal.cong(Nat, Nat, x => nat.pred(x),
        1n+p, 1n+Nat.add(j, 1n+Nat.add(p, m)), e), len.succ(j, Nat.add(p, m))))

# texts that compare equal are as long as each other
def len.order(
  a: String,
  b: String,
  c: Cmp,
  e: {Cmp.is_eq(String.order.go(a, b, c)) == True{} : Bool}
) -> {String.length(a) == String.length(b) : Nat}:
  match a b c:
    case SNil{} SNil{} _:
      {==}
    case SNil{} SCon{h, t} EQ{}:
      M1.absurd(&2, {0n == 1n+String.length(t) : Nat}, e)
    case SNil{} SCon{h, t} LT{}:
      M1.absurd(&2, {0n == 1n+String.length(t) : Nat}, e)
    case SNil{} SCon{h, t} GT{}:
      M1.absurd(&2, {0n == 1n+String.length(t) : Nat}, e)
    case SCon{h, t} SNil{} EQ{}:
      M1.absurd(&2, {1n+String.length(t) == 0n : Nat}, e)
    case SCon{h, t} SNil{} LT{}:
      M1.absurd(&2, {1n+String.length(t) == 0n : Nat}, e)
    case SCon{h, t} SNil{} GT{}:
      M1.absurd(&2, {1n+String.length(t) == 0n : Nat}, e)
    case SCon{Chr{x}, +t} SCon{Chr{y}, +u} EQ{}:
      Equal.cong(Nat, Nat, n => 1n+n, String.length(t), String.length(u),
        len.order(t, u, U32.cmp(x, y), e))
    case SCon{g, t} SCon{h, u} LT{}:
      M1.absurd(&2, {1n+String.length(t) == 1n+String.length(u) : Nat}, e)
    case SCon{g, t} SCon{h, u} GT{}:
      M1.absurd(&2, {1n+String.length(t) == 1n+String.length(u) : Nat}, e)

# a text longer than the first of a list and all the others together is not
# the first, so it is in the list when it is one of the others
def longer.at(
  hit: Bool,
  +h: String,
  +more: Nat,
  +text: String,
  +j: Nat,
  rest: Bool,
  e: {String.length(text) == 1n+Nat.add(j, Nat.add(String.length(h), more)) : Nat},
  eh: {String.eq(h, text) == hit : Bool},
  er: {rest == False{} : Bool}
) -> {List.any.if(_u => rest, hit) == False{} : Bool}:
  match hit:
    case True{}:
      M1.bit.gone(&2, {True{} == False{} : Bool}, len.gap(String.length(h), j,
        more, Equal.trans(Nat, String.length(h), String.length(text),
        1n+Nat.add(j, Nat.add(String.length(h), more)), len.order(h, text,
        EQ{}, eh), e)))
    case False{}:
      er

# a text longer than all of a list's together is not in the list
def longer(
  xs: List<&2, String>,
  +text: String,
  +j: Nat,
  +e: {String.length(text) == 1n+Nat.add(j, String.length(String.concat(xs))) : Nat}
) -> {List.contains(~String, ~String.eq, xs, text) == False{} : Bool}:
  match xs:
    case []:
      {==}
    case +h <> +t:
      +more = String.length(String.concat(t))
      +len = String.length(h)
      +es = Equal.trans(Nat, String.length(text), 1n+Nat.add(j,
        String.length(h ++ String.concat(t))), 1n+Nat.add(j, Nat.add(len,
        more)), e, Equal.cong(Nat, Nat, n => 1n+Nat.add(j, n),
        String.length(h ++ String.concat(t)), Nat.add(len, more),
        len.append(h, String.concat(t))))
      longer.at(String.eq(h, text), h, more, text, j,
        List.contains(~String, ~String.eq, t, text), es, {==},
        longer(t, text, Nat.add(j, len), Equal.trans(Nat, String.length(text),
        1n+Nat.add(j, Nat.add(len, more)), 1n+Nat.add(Nat.add(j, len), more),
        es, Equal.cong(Nat, Nat, n => 1n+n, Nat.add(j, Nat.add(len, more)),
        Nat.add(Nat.add(j, len), more), len.assoc(j, len, more)))))
