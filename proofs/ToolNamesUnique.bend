# proofs of laws/ToolNamesUnique.bend
import Base
import ezjson@1.15.0.0/main.bend as Json
import ../src/openapi.bend as Openapi
import ../laws/ToolNamesUnique.bend as Laws
import ./lemmas/BoolCharStringFacts.bend as M1
import ./lemmas/LongerTextNotInList.bend as M2

def Laws.oas_fresh_take(left, n, name, used, e):
  f = Equal.sym(Bool, Openapi.taken(used, name ++ "_" ++ Nat.show(n)), False{},
    e)
  %f : {Openapi.fresh.at(_, name ++ "_" ++ Nat.show(n), _u =>
    Openapi.fresh.go(left, 1n+n, name, used)) == name ++ "_" ++ Nat.show(n)
    : String}
  {==}

def Laws.oas_fresh_next(left, n, name, used, e):
  f = Equal.sym(Bool, Openapi.taken(used, name ++ "_" ++ Nat.show(n)), True{},
    e)
  %f : {Openapi.fresh.at(_, name ++ "_" ++ Nat.show(n), _u =>
    Openapi.fresh.go(left, 1n+n, name, used))
    == Openapi.fresh.go(left, 1n+n, name, used) : String}
  {==}

def Laws.oas_fresh_first(n, name, used, e):
  Laws.oas_fresh_take(List.length(&2, String, used), n, name, used, e)

# the name tried last is longer than all those in use together
def fresh.last(
  +name: String,
  +used: List<&2, String>
) -> {Openapi.taken(used, name ++ "_" ++ String.concat(used)) == False{} : Bool}:
  M2.longer(used, name ++ "_" ++ String.concat(used),
    String.length(name), Equal.trans(Nat, String.length(name ++ "_"
    ++ String.concat(used)), Nat.add(String.length(name),
    1n+String.length(String.concat(used))), 1n+Nat.add(String.length(name),
    String.length(String.concat(used))), M2.len.append(name, "_"
    ++ String.concat(used)), M2.len.succ(String.length(name),
    String.length(String.concat(used)))))

# a name tried is given only when it is not in use
def fresh.tried(
  hit: Bool,
  +one: String,
  +left: Nat,
  +n: Nat,
  +name: String,
  +used: List<&2, String>,
  e: {Openapi.taken(used, one) == hit : Bool},
  next: {Openapi.taken(used, Openapi.fresh.go(left, 1n+n, name, used)) == False{} : Bool}
) -> {Openapi.taken(used, Openapi.fresh.at(hit, one, _u =>
  Openapi.fresh.go(left, 1n+n, name, used))) == False{} : Bool}:
  match hit:
    case True{}:
      next
    case False{}:
      e

# so whatever the number of tries, the name found is not in use
def fresh.free(
  tries: Nat,
  +n: Nat,
  +name: String,
  +used: List<&2, String>
) -> {Openapi.taken(used, Openapi.fresh.go(tries, n, name, used)) == False{} : Bool}:
  match tries:
    case 0n:
      fresh.last(name, used)
    case 1n+(+left):
      fresh.tried(Openapi.taken(used, name ++ "_" ++ Nat.show(n)), name ++ "_"
        ++ Nat.show(n), left, n, name, used, {==}, fresh.free(left, 1n+n, name,
        used))

def Laws.oas_fresh(n, name, used):
  fresh.free(1n+List.length(&2, String, used), n, name, used)

def Laws.oas_unique_keep(one, rest, used, seen, e):
  f = Equal.sym(Bool, Openapi.taken(used, Openapi.name(one)), False{}, e)
  %f : {Openapi.unique.at(_, one, rest, used, seen) <> Openapi.unique(rest,
    Openapi.name(Openapi.unique.at(_, one, rest, used, seen)) <> used,
    Openapi.name(one) <> seen) == one <> Openapi.unique(rest,
    Openapi.name(one) <> used, Openapi.name(one) <> seen)
    : List<&2, Openapi.Op>}
  {==}

# the name of a renamed operation is the one it was given
def renamed.name(
  oper: Openapi.Op,
  to: String
) -> {Openapi.name(Openapi.renamed(oper, to)) == to : String}:
  match oper:
    case Openapi.Op{name, description, input, method, path, params, media}:
      {==}

# a name found in neither the first of a list nor the rest is not in it,
# and the same of a longer list whose rest has it no more often
def taken.first.at(
  hit: Bool,
  long: Bool,
  short: Bool,
  e: {List.any.if(_u => long, hit) == False{} : Bool},
  next: {long == False{} : Bool} -> {short == False{} : Bool}
) -> {List.any.if(_u => short, hit) == False{} : Bool}:
  match hit:
    case True{}:
      e
    case False{}:
      next(e)

# a name that is not in two lists together is not in the first
def taken.first(
  xs: List<&2, String>,
  +ys: List<&2, String>,
  +name: String,
  e: {Openapi.taken(List.append(&2, String, xs, ys), name) == False{} : Bool}
) -> {Openapi.taken(xs, name) == False{} : Bool}:
  match xs:
    case []:
      {==}
    case h <> +t:
      taken.first.at(String.eq(h, name), Openapi.taken(List.append(&2, String, t,
        ys), name), Openapi.taken(t, name), e, e2 => taken.first(t, ys, name,
        e2))

# the name an operation is given is none of those given before it
def unique.free(
  dup: Bool,
  +one: Openapi.Op,
  +rest: List<&2, Openapi.Op>,
  +used: List<&2, String>,
  +seen: List<&2, String>,
  e: {Openapi.taken(used, Openapi.name(one)) == dup : Bool}
) -> {Openapi.taken(used, Openapi.name(Openapi.unique.at(dup, one, rest, used, seen))) == False{} : Bool}:
  match dup:
    case False{}:
      e
    case True{}:
      +all = List.append(&2, String, used, Openapi.names(rest))
      +new = Openapi.fresh(1n+Openapi.times(seen, Openapi.name(one)), Openapi.name(one), all)
      f = Equal.sym(String, Openapi.name(Openapi.renamed(one, new)), new,
        renamed.name(one, new))
      %f : {Openapi.taken(used, _) == False{} : Bool}
      taken.first(used, Openapi.names(rest), new, Laws.oas_fresh(1n+Openapi.times(seen,
        Openapi.name(one)), Openapi.name(one), all))

# operations made unique have names apart from those used and each other
def unique.apart(
  opers: List<&2, Openapi.Op>,
  +used: List<&2, String>,
  +seen: List<&2, String>
) -> {Laws.apart(Openapi.names(Openapi.unique(opers, used, seen)), used) == True{} : Bool}:
  match opers:
    case []:
      {==}
    case +one <> +rest:
      +got = Openapi.unique.at(Openapi.taken(used, Openapi.name(one)), one, rest,
        used, seen)
      f = Equal.sym(Bool, Openapi.taken(used, Openapi.name(got)), False{},
        unique.free(Openapi.taken(used, Openapi.name(one)), one, rest, used, seen,
        {==}))
      %f : {Bool.and(Bool.not(_), Laws.apart(Openapi.names(Openapi.unique(rest,
        Openapi.name(got) <> used, Openapi.name(one) <> seen)), Openapi.name(got) <> used)) == True{}
        : Bool}
      unique.apart(rest, Openapi.name(got) <> used, Openapi.name(one) <> seen)

def Laws.oas_unique(doc):
  unique.apart(Openapi.paths(Openapi.members(Json.get(doc, "paths")), doc), [], [])

# renaming an operation twice is renaming it once
def renamed.twice(
  oper: Openapi.Op,
  a: String,
  b: String
) -> {Openapi.renamed(Openapi.renamed(oper, a), b) == Openapi.renamed(oper, b) : Openapi.Op}:
  match oper:
    case Openapi.Op{name, description, input, method, path, params, media}:
      {==}

# an operation given a name is the one it was but for the name
def unique.same(
  dup: Bool,
  +one: Openapi.Op,
  +rest: List<&2, Openapi.Op>,
  +used: List<&2, String>,
  +seen: List<&2, String>
) -> {Openapi.renamed(Openapi.unique.at(dup, one, rest, used, seen), "") == Openapi.renamed(one, "") : Openapi.Op}:
  match dup:
    case False{}:
      {==}
    case True{}:
      renamed.twice(one, Openapi.fresh(1n+Openapi.times(seen, Openapi.name(one)), Openapi.name(one), List.append(&2,
        String, used, Openapi.names(rest))), "")

def Laws.oas_unique_rest(opers, used, seen):
  match opers:
    case []:
      {==}
    case +one <> +rest:
      +got = Openapi.unique.at(Openapi.taken(used, Openapi.name(one)), one, rest,
        used, seen)
      f = Equal.sym(Openapi.Op, Openapi.renamed(got, ""), Openapi.renamed(one,
        ""), unique.same(Openapi.taken(used, Openapi.name(one)), one, rest,
        used, seen))
      %f : {_ <> Laws.nameless(Openapi.unique(rest,
        Openapi.name(got) <> used, Openapi.name(one) <> seen))
        == Openapi.renamed(one, "") <> Laws.nameless(rest)
        : List<&2, Openapi.Op>}
      Equal.cong(List<&2, Openapi.Op>, List<&2, Openapi.Op>,
        r => Openapi.renamed(one, "") <> r, Laws.nameless(Openapi.unique(rest,
        Openapi.name(got) <> used, Openapi.name(one) <> seen)), Laws.nameless(rest),
        Laws.oas_unique_rest(rest, Openapi.name(got) <> used, Openapi.name(one)
        <> seen))

def Laws.oas_unique_fresh(one, rest, used, seen, name, en, e):
  f = Equal.sym(Bool, Openapi.taken(used, Openapi.name(one)), True{}, e)
  g = Equal.sym(String, Openapi.name(Openapi.renamed(one, name)), name,
    renamed.name(one, name))
  h = Equal.sym(String, Openapi.fresh(1n+Openapi.times(seen,
    Openapi.name(one)), Openapi.name(one), List.append(&2, String, used,
    Openapi.names(rest))), name, en)
  %f : {Openapi.unique.at(_, one, rest, used, seen) <> Openapi.unique(rest,
    Openapi.name(Openapi.unique.at(_, one, rest, used, seen)) <> used,
    Openapi.name(one) <> seen)
    == Openapi.renamed(one, name) <> Openapi.unique(rest, name <> used,
      Openapi.name(one) <> seen) : List<&2, Openapi.Op>}
  %h : {Openapi.renamed(one, _) <> Openapi.unique(rest,
    Openapi.name(Openapi.renamed(one, _)) <> used, Openapi.name(one) <> seen)
    == Openapi.renamed(one, name) <> Openapi.unique(rest, name <> used,
      Openapi.name(one) <> seen) : List<&2, Openapi.Op>}
  %g : {Openapi.renamed(one, name) <> Openapi.unique(rest, _ <> used,
    Openapi.name(one) <> seen)
    == Openapi.renamed(one, name) <> Openapi.unique(rest, name <> used,
      Openapi.name(one) <> seen) : List<&2, Openapi.Op>}
  {==}
