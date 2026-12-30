# proofs of laws/SchemasMappedToJsonSchema.bend
import Base
import ezjson@1.10.0.0/main.bend as Json
import ezjson@1.10.0.0/src/value.bend as Value
import ../src/openapi.bend as Openapi
import ../laws/SchemasMappedToJsonSchema.bend as Laws

def Laws.oas_number(typ, e):
  f = Equal.sym(Bool, Openapi.is_str(typ, "integer"), True{}, e)
  %f : {Bool.pick(Value.Json, _, Json.str("number"), typ) == Json.str("number")
    : Value.Json}
  {==}

def Laws.oas_number_other(typ, e):
  f = Equal.sym(Bool, Openapi.is_str(typ, "integer"), False{}, e)
  %f : {Bool.pick(Value.Json, _, Json.str("number"), typ) == typ : Value.Json}
  {==}

def Laws.oas_drop_last(_key):
  {==}

def Laws.oas_drop_hit(k2, v2, rest, key, e):
  f = Equal.sym(Bool, String.eq(k2, key), True{}, e)
  %f : {Openapi.drop.at(_, k2, v2, Openapi.drop(rest, key))
    == Openapi.drop(rest, key) : List<&2, Openapi.Mem()>}
  {==}

def Laws.oas_drop_miss(k2, v2, rest, key, e):
  f = Equal.sym(Bool, String.eq(k2, key), False{}, e)
  %f : {Openapi.drop.at(_, k2, v2, Openapi.drop(rest, key))
    == (k2, v2) <> Openapi.drop(rest, key) : List<&2, Openapi.Mem()>}
  {==}

def Laws.oas_own(_exact, _ps):
  {==}

def Laws.oas_bound_strict(ps, limit, strict, e):
  f = Equal.sym(Value.Json, Openapi.value(ps, strict), Value.JBool{True{}}, e)
  %f : {Openapi.bound.at(Openapi.flag(_), ps, limit, strict)
    == Openapi.rekey(Openapi.drop(ps, strict), limit, strict)
    : List<&2, Openapi.Mem()>}
  {==}

def Laws.oas_bound_loose(ps, limit, strict, e):
  f = Equal.sym(Value.Json, Openapi.value(ps, strict), Value.JBool{False{}}, e)
  %f : {Openapi.bound.at(Openapi.flag(_), ps, limit, strict)
    == Openapi.drop(ps, strict) : List<&2, Openapi.Mem()>}
  {==}

def Laws.oas_bound_other(ps, limit, strict, e):
  f = Equal.sym(Maybe<&2, Bool>, Openapi.flag(Openapi.value(ps, strict)),
    None{}, e)
  %f : {Openapi.bound.at(_, ps, limit, strict) == ps
    : List<&2, Openapi.Mem()>}
  {==}

def Laws.oas_rekey_hit(k2, val, rest, key, to, e):
  f = Equal.sym(Bool, String.eq(k2, key), True{}, e)
  %f : {(Openapi.rekey.at(_, k2, to), val) <> Openapi.rekey(rest, key, to)
    == (to, val) <> Openapi.rekey(rest, key, to) : List<&2, Openapi.Mem()>}
  {==}

def Laws.oas_rekey_miss(k2, val, rest, key, to, e):
  f = Equal.sym(Bool, String.eq(k2, key), False{}, e)
  %f : {(Openapi.rekey.at(_, k2, to), val) <> Openapi.rekey(rest, key, to)
    == (k2, val) <> Openapi.rekey(rest, key, to) : List<&2, Openapi.Mem()>}
  {==}

def Laws.oas_typed_none(_ps, _exact, _nullable):
  {==}

def Laws.oas_typed(_ps, _typ):
  {==}

def Laws.oas_typed_exact(_ps, _typ):
  {==}

def Laws.oas_typed_null(_ps, _typ, _exact):
  {==}

def Laws.oas_null_name(_name):
  {==}

def Laws.oas_shape(less, pairs, exact, ps, e):
  %e : {Openapi.shape(1n+less, Value.JObj{pairs}, Openapi.ASchema{exact})
    == Value.JObj{Openapi.shape(less, Openapi.cells(_), Openapi.reading(exact,
      Openapi.value(_, "type")))} : Value.Json}
  {==}

def Laws.oas_reading(_exact, _typ):
  {==}

def Laws.oas_hold_properties(_less, _cs, _rest, _props, _items):
  {==}

def Laws.oas_hold_items(_less, _item, _rest, _props, _items):
  {==}

def Laws.oas_hold_not(_less, _item, _rest, _props, _items):
  {==}

def Laws.oas_hold_additional(_less, _item, _rest, _props, _items):
  {==}

def Laws.oas_hold_all_of(_less, _cs, _rest, _props, _items):
  {==}

def Laws.oas_hold_any_of(_less, _cs, _rest, _props, _items):
  {==}

def Laws.oas_hold_one_of(_less, _cs, _rest, _props, _items):
  {==}

def Laws.oas_hold_plain(less, key, item, rest, props, items, e):
  f = Equal.sym(Openapi.Holds, Openapi.holds(key), Openapi.Plain{}, e)
  %f : {Value.JPair{key, Openapi.held(_, item,
    cs => Openapi.shape(less, cs, Openapi.AProps{props}),
    got => Openapi.shape(less, got, Openapi.ASchema{items}),
    got => Openapi.shape(less, got, Openapi.ASchema{True{}}),
    cs => Openapi.shape(less, cs, Openapi.AList{})), Openapi.shape(1n+less,
    rest, Openapi.AMembers{props, items})} == Value.JPair{key, item,
    Openapi.shape(1n+less, rest, Openapi.AMembers{props, items})}
    : Value.Json}
  {==}

def Laws.oas_holds_plain(key, ep, ei, es, eo):
  fp = Equal.sym(Bool, String.eq(key, "properties"), False{}, ep)
  fi = Equal.sym(Bool, String.eq(key, "items"), False{}, ei)
  fs = Equal.sym(Bool, List.contains(~String, ~String.eq, ["allOf", "anyOf",
    "oneOf"], key), False{}, es)
  fo = Equal.sym(Bool, List.contains(~String, ~String.eq, ["not",
    "additionalProperties"], key), False{}, eo)
  %fp : {Bool.pick(Openapi.Holds, _, Openapi.Props{}, Bool.pick(Openapi.Holds,
    String.eq(key, "items"), Openapi.Items{}, Bool.pick(Openapi.Holds,
    List.contains(~String, ~String.eq, ["allOf", "anyOf", "oneOf"], key),
    Openapi.Several{}, Bool.pick(Openapi.Holds, List.contains(~String,
    ~String.eq, ["not", "additionalProperties"], key), Openapi.One{},
    Openapi.Plain{})))) == Openapi.Plain{} : Openapi.Holds}
  %fi : {Bool.pick(Openapi.Holds, _, Openapi.Items{}, Bool.pick(Openapi.Holds,
    List.contains(~String, ~String.eq, ["allOf", "anyOf", "oneOf"], key),
    Openapi.Several{}, Bool.pick(Openapi.Holds, List.contains(~String,
    ~String.eq, ["not", "additionalProperties"], key), Openapi.One{},
    Openapi.Plain{}))) == Openapi.Plain{} : Openapi.Holds}
  %fs : {Bool.pick(Openapi.Holds, _, Openapi.Several{}, Bool.pick(Openapi.Holds,
    List.contains(~String, ~String.eq, ["not", "additionalProperties"], key),
    Openapi.One{}, Openapi.Plain{})) == Openapi.Plain{} : Openapi.Holds}
  %fo : {Bool.pick(Openapi.Holds, _, Openapi.One{}, Openapi.Plain{})
    == Openapi.Plain{} : Openapi.Holds}
  {==}

def Laws.oas_list_schema(_less, _item, _rest):
  {==}

def Laws.oas_prop_schema(_less, _key, _cs, _rest, _exact):
  {==}

def Laws.oas_prop_map(_cs):
  {==}

def Laws.oas_prop_keep(_flag):
  {==}
