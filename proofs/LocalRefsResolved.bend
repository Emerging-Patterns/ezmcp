# proofs of laws/LocalRefsResolved.bend
import Base
import ezjson@1.15.0.0/main.bend as Json
import ezjson@1.15.0.0/src/value.bend as Value
import ezhttp@0.62.0.0/src/qs.bend as Qs
import ../src/openapi.bend as Openapi
import ../laws/LocalRefsResolved.bend as Laws

def Laws.oas_token_slash(_rest):
  {==}

def Laws.oas_token_tilde(_rest):
  {==}

def Laws.oas_resolve_local(doc, ref, e):
  f = Equal.sym(Bool, String.starts_with(ref, "#/"), True{}, e)
  %f : {Openapi.resolve.at(_, doc, ref)
    == Openapi.walk(String.split(Qs.unquote(String.drop(ref, 2n)), '/'), doc)
    : Maybe<&2, Value.Json>}
  {==}

def Laws.oas_resolve_other(doc, ref, e):
  f = Equal.sym(Bool, String.starts_with(ref, "#/"), False{}, e)
  %f : {Openapi.resolve.at(_, doc, ref) == None{} : Maybe<&2, Value.Json>}
  {==}

def Laws.oas_walk_done(_val):
  {==}

def Laws.oas_walk_step(tok, rest, val, next, e):
  f = Equal.sym(Maybe<&2, Value.Json>, Openapi.step(val, Openapi.token(tok)),
    Some{next}, e)
  %f : {Openapi.walk.on(_, got => Openapi.walk(rest, got))
    == Openapi.walk(rest, next) : Maybe<&2, Value.Json>}
  {==}

def Laws.oas_walk_miss(tok, rest, val, e):
  f = Equal.sym(Maybe<&2, Value.Json>, Openapi.step(val, Openapi.token(tok)),
    None{}, e)
  %f : {Openapi.walk.on(_, got => Openapi.walk(rest, got)) == None{}
    : Maybe<&2, Value.Json>}
  {==}

def Laws.oas_step_member(val, key, ea, eh):
  fa = Equal.sym(Bool, Json.is_arr(val), False{}, ea)
  fh = Equal.sym(Bool, Json.has(val, key), True{}, eh)
  %fa : {Openapi.step.at(_, val, key) == Some{Json.get(val, key)}
    : Maybe<&2, Value.Json>}
  %fh : {Openapi.member.at(_, Json.get(val, key)) == Some{Json.get(val, key)}
    : Maybe<&2, Value.Json>}
  {==}

def Laws.oas_step_missing(val, key, ea, eh):
  fa = Equal.sym(Bool, Json.is_arr(val), False{}, ea)
  fh = Equal.sym(Bool, Json.has(val, key), False{}, eh)
  %fa : {Openapi.step.at(_, val, key) == None{} : Maybe<&2, Value.Json>}
  %fh : {Openapi.member.at(_, Json.get(val, key)) == None{}
    : Maybe<&2, Value.Json>}
  {==}

def Laws.oas_step_item(val, key, e):
  f = Equal.sym(Bool, Json.is_arr(val), True{}, e)
  %f : {Openapi.step.at(_, val, key) == Openapi.nth(Json.items(val), 0n, key)
    : Maybe<&2, Value.Json>}
  {==}

def Laws.oas_nth_hit(one, rest, n, key, e):
  f = Equal.sym(Bool, String.eq(Nat.show(n), key), True{}, e)
  %f : {Openapi.nth.at(_, one, _u => Openapi.nth(rest, 1n+n, key)) == Some{one}
    : Maybe<&2, Value.Json>}
  {==}

def Laws.oas_nth_next(one, rest, n, key, e):
  f = Equal.sym(Bool, String.eq(Nat.show(n), key), False{}, e)
  %f : {Openapi.nth.at(_, one, _u => Openapi.nth(rest, 1n+n, key))
    == Openapi.nth(rest, 1n+n, key) : Maybe<&2, Value.Json>}
  {==}

def Laws.oas_nth_end(_n, _key):
  {==}

def Laws.oas_merge_bare(_target):
  {==}

def Laws.oas_merge_sib(_one, _rest, _target):
  {==}

def Laws.oas_merge_add_hit(key, val, rest, sib, e):
  f = Equal.sym(Bool, Openapi.named(sib, key), True{}, e)
  %f : {Openapi.merge.add(rest, Openapi.merge.one(_, sib, key, val))
    == Openapi.merge.add(rest, sib) : List<&2, Openapi.Mem()>}
  {==}

def Laws.oas_merge_add_miss(key, val, rest, sib, e):
  f = Equal.sym(Bool, Openapi.named(sib, key), False{}, e)
  %f : {Openapi.merge.add(rest, Openapi.merge.one(_, sib, key, val))
    == Openapi.merge.add(rest, List.append(&2, Openapi.Mem(), sib, [(key, val)]))
    : List<&2, Openapi.Mem()>}
  {==}

def Laws.oas_deref_cycle(less, pairs, doc, refs, ref, er, es):
  fr = Equal.sym(Maybe<&2, String>, Openapi.ref.of(pairs), Some{ref}, er)
  fs = Equal.sym(Bool, Openapi.seen(refs, ref), True{}, es)
  %fr : {Openapi.deref.obj(_, doc, refs,
    _u => Value.JObj{Openapi.deref(1n+less, pairs, doc, refs)},
    got => target => Openapi.deref(less, target, doc, got <> refs))
    == Openapi.cyclic() : Value.Json}
  %fs : {Openapi.deref.ref(_, ref, doc,
    _u => Value.JObj{Openapi.deref(1n+less, pairs, doc, refs)},
    got => target => Openapi.deref(less, target, doc, got <> refs))
    == Openapi.cyclic() : Value.Json}
  {==}

def Laws.oas_deref_plain(less, pairs, doc, refs, er):
  fr = Equal.sym(Maybe<&2, String>, Openapi.ref.of(pairs), None{}, er)
  %fr : {Openapi.deref.obj(_, doc, refs,
    _u => Value.JObj{Openapi.deref(1n+less, pairs, doc, refs)},
    got => target => Openapi.deref(less, target, doc, got <> refs))
    == Value.JObj{Openapi.deref(1n+less, pairs, doc, refs)} : Value.Json}
  {==}

def Laws.oas_deref_follow(less, pairs, doc, refs, ref, target, er, es, et):
  fr = Equal.sym(Maybe<&2, String>, Openapi.ref.of(pairs), Some{ref}, er)
  fs = Equal.sym(Bool, Openapi.seen(refs, ref), False{}, es)
  ft = Equal.sym(Maybe<&2, Value.Json>, Openapi.resolve(doc, ref), Some{target},
    et)
  %fr : {Openapi.deref.obj(_, doc, refs,
    _u => Value.JObj{Openapi.deref(1n+less, pairs, doc, refs)},
    got => tg => Openapi.deref(less, tg, doc, got <> refs))
    == Openapi.merge(Openapi.drop(Openapi.members(Value.JObj{Openapi.deref(1n+less,
      pairs, doc, refs)}), "$ref"), Openapi.deref(less, target, doc, ref <> refs))
    : Value.Json}
  %fs : {Openapi.deref.ref(_, ref, doc,
    _u => Value.JObj{Openapi.deref(1n+less, pairs, doc, refs)},
    got => tg => Openapi.deref(less, tg, doc, got <> refs))
    == Openapi.merge(Openapi.drop(Openapi.members(Value.JObj{Openapi.deref(1n+less,
      pairs, doc, refs)}), "$ref"), Openapi.deref(less, target, doc, ref <> refs))
    : Value.Json}
  %ft : {Openapi.deref.found(_,
    _u => Value.JObj{Openapi.deref(1n+less, pairs, doc, refs)},
    tg => Openapi.deref(less, tg, doc, ref <> refs))
    == Openapi.merge(Openapi.drop(Openapi.members(Value.JObj{Openapi.deref(1n+less,
      pairs, doc, refs)}), "$ref"), Openapi.deref(less, target, doc, ref <> refs))
    : Value.Json}
  {==}

def Laws.oas_deref_lost(less, pairs, doc, refs, ref, er, es, et):
  fr = Equal.sym(Maybe<&2, String>, Openapi.ref.of(pairs), Some{ref}, er)
  fs = Equal.sym(Bool, Openapi.seen(refs, ref), False{}, es)
  ft = Equal.sym(Maybe<&2, Value.Json>, Openapi.resolve(doc, ref), None{}, et)
  %fr : {Openapi.deref.obj(_, doc, refs,
    _u => Value.JObj{Openapi.deref(1n+less, pairs, doc, refs)},
    got => tg => Openapi.deref(less, tg, doc, got <> refs))
    == Value.JObj{Openapi.deref(1n+less, pairs, doc, refs)} : Value.Json}
  %fs : {Openapi.deref.ref(_, ref, doc,
    _u => Value.JObj{Openapi.deref(1n+less, pairs, doc, refs)},
    got => tg => Openapi.deref(less, tg, doc, got <> refs))
    == Value.JObj{Openapi.deref(1n+less, pairs, doc, refs)} : Value.Json}
  %ft : {Openapi.deref.found(_,
    _u => Value.JObj{Openapi.deref(1n+less, pairs, doc, refs)},
    tg => Openapi.deref(less, tg, doc, ref <> refs))
    == Value.JObj{Openapi.deref(1n+less, pairs, doc, refs)} : Value.Json}
  {==}
