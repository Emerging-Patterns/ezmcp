# `2025-11-25/server/tools#tool-names`: "Tool names SHOULD be unique within a
# server"; `server/tools#tool`: `name` is the "Unique identifier for the
# tool". A tool is called by its name alone, so of two operations with one
# name only one could be called. Names made from different operations can
# meet: `GET /users/{id}/posts` and `GET /users/posts` with no operationId
# are both `GetUsersPosts`, and the operationIds `pets.list` and `pets_list`
# are both `pets_list` once written with the characters a name may have. No
# two operations of a document (`ops`) have one name. An operation whose name
# no operation before it has keeps it. One whose name is taken has a number
# after it instead: the second operation of a name is `name_2`, the third
# `name_3` and so on, or the next number whose name is no operation's, before
# it or after (openapi-mcp-generator keeps names apart too, with the start of
# a SHA-1 in place of the number). Nothing but names changes, and the
# operations keep their order
import Base
import ezjson@1.10.0.0/src/value.bend as Value
import ../src/openapi.bend as Openapi

# whether no text of a list is in `seen` or before it in the list
def apart(xs: List<&2, String>, +seen: List<&2, String>) -> Bool:
  match xs:
    case []:
      True{}
    case +one <> rest:
      Bool.and(Bool.not(List.contains(~String, ~String.eq, seen, one)),
        apart(rest, one <> seen))

# every operation's name is ""
def nameless(opers: List<&2, Openapi.Op>) -> List<&2, Openapi.Op>:
  match opers:
    case []:
      []
    case one <> rest:
      Openapi.renamed(one, "") <> nameless(rest)

# LAW: no two operations of a document have one name
law oas_unique:
  for +doc: Value.Json
  {apart(Openapi.names(Openapi.ops(doc)), []) == True{} : Bool}

# LAW: but for the names they are the operations there were, in order
law oas_unique_rest:
  for opers: List<&2, Openapi.Op>
  for +used: List<&2, String>
  for +seen: List<&2, String>
  {nameless(Openapi.unique(opers, used, seen)) == nameless(opers)
    : List<&2, Openapi.Op>}

# LAW: an operation whose name is not taken keeps it
law oas_unique_keep:
  for +one: Openapi.Op
  for +rest: List<&2, Openapi.Op>
  for +used: List<&2, String>
  for +seen: List<&2, String>
  for e: {Openapi.taken(used, Openapi.name(one)) == False{} : Bool}
  {Openapi.unique(one <> rest, used, seen) == one <> Openapi.unique(rest,
    Openapi.name(one) <> used, Openapi.name(one) <> seen)
    : List<&2, Openapi.Op>}

# LAW: one whose name is taken has a fresh one, of no operation before it
# or after, numbered from how many before it had that name
law oas_unique_fresh:
  for +one: Openapi.Op
  for +rest: List<&2, Openapi.Op>
  for +used: List<&2, String>
  for +seen: List<&2, String>
  for +name: String
  for en: {Openapi.fresh(1n+Openapi.times(seen, Openapi.name(one)),
    Openapi.name(one), List.append(&2, String, used, Openapi.names(rest)))
    == name : String}
  for e: {Openapi.taken(used, Openapi.name(one)) == True{} : Bool}
  {Openapi.unique(one <> rest, used, seen) == Openapi.renamed(one, name)
    <> Openapi.unique(rest, name <> used, Openapi.name(one) <> seen)
    : List<&2, Openapi.Op>}

# LAW: a fresh name is not one of those in use
law oas_fresh:
  for +n: Nat
  for +name: String
  for +used: List<&2, String>
  {Openapi.taken(used, Openapi.fresh(n, name, used)) == False{} : Bool}

# LAW: it is the name with the number when that is not in use
law oas_fresh_first:
  for +n: Nat
  for +name: String
  for +used: List<&2, String>
  for e: {Openapi.taken(used, name ++ "_" ++ Nat.show(n)) == False{} : Bool}
  {Openapi.fresh(n, name, used) == name ++ "_" ++ Nat.show(n) : String}

# LAW: a number tried is the one when its name is not in use
law oas_fresh_take:
  for left: Nat
  for +n: Nat
  for +name: String
  for +used: List<&2, String>
  for e: {Openapi.taken(used, name ++ "_" ++ Nat.show(n)) == False{} : Bool}
  {Openapi.fresh.go(1n+left, n, name, used) == name ++ "_" ++ Nat.show(n)
    : String}

# LAW: and is passed over for the next when it is
law oas_fresh_next:
  for left: Nat
  for +n: Nat
  for +name: String
  for +used: List<&2, String>
  for e: {Openapi.taken(used, name ++ "_" ++ Nat.show(n)) == True{} : Bool}
  {Openapi.fresh.go(1n+left, n, name, used)
    == Openapi.fresh.go(left, 1n+n, name, used) : String}
