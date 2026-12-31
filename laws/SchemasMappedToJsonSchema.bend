# `oas/v3.0.3#schema-object`: nullable "A true value adds "null" to the
# allowed type specified by the type keyword, only if type is explicitly
# defined within the same Schema Object", and `nullable`, `example`, `xml`,
# `externalDocs`, `deprecated`, `readOnly` and `writeOnly` are OpenAPI's own
# fields; its `exclusiveMinimum` and `exclusiveMaximum` are JSON Schema's of
# 2016, booleans that say whether `minimum` and `maximum` are exclusive
# (draft-wright-json-schema-validation-00 §5.3 and §5.5), where JSON Schema
# now has the limit itself there; `allOf`, `oneOf`, `anyOf`, `not`, `items`,
# `properties` and `additionalProperties` hold Schema Objects.
# `server/tools#tool`: the input schema is JSON Schema, of 2020-12 unless it
# says otherwise. A Schema Object becomes an input schema member by member, in
# order: those seven fields are left out; a boolean `exclusiveMinimum` is left
# out, and when it is true `minimum` has its name (and `maximum` likewise);
# `nullable` true makes an explicit `type` admit `null` (a name as an array of
# it and `"null"`, an array of names with `"null"` added when it lacks it);
# every other member is kept as it is. Every Schema Object those seven members
# hold is mapped the same way, however deep, whatever the `type`; among
# `properties` a boolean schema is kept and any other value left out. `type`
# `integer` becomes `number` where openapi-mcp-generator has it so: in the
# schema itself, and from there in the properties of a schema of the type
# `"object"` and the items of one of the type `"array"`; any other schema is
# `exact` and keeps `integer`
import Base
import ezjson@1.14.0.0/main.bend as Json
import ezjson@1.14.0.0/src/value.bend as Value
import ../src/openapi.bend as Openapi

# LAW: integer is number
law oas_number:
  for +typ: Value.Json
  for e: {Openapi.is_str(typ, "integer") == True{} : Bool}
  {Openapi.number(typ) == Json.str("number") : Value.Json}

# LAW: any other type is as it is
law oas_number_other:
  for +typ: Value.Json
  for e: {Openapi.is_str(typ, "integer") == False{} : Bool}
  {Openapi.number(typ) == typ : Value.Json}

# LAW: dropping from no members leaves none
law oas_drop_last:
  for key: String
  {Openapi.drop([], key) == [] : List<&2, Openapi.Mem()>}

# LAW: a member of the name is left out
law oas_drop_hit:
  for +k2: String
  for v2: Value.Json
  for rest: List<&2, Openapi.Mem()>
  for +key: String
  for e: {String.eq(k2, key) == True{} : Bool}
  {Openapi.drop((k2, v2) <> rest, key) == Openapi.drop(rest, key)
    : List<&2, Openapi.Mem()>}

# LAW: and any other kept, in order
law oas_drop_miss:
  for +k2: String
  for v2: Value.Json
  for rest: List<&2, Openapi.Mem()>
  for +key: String
  for e: {String.eq(k2, key) == False{} : Bool}
  {Openapi.drop((k2, v2) <> rest, key) == (k2, v2) <> Openapi.drop(rest, key)
    : List<&2, Openapi.Mem()>}

# LAW: a schema's members are these, mapped
law oas_own:
  for exact: Bool
  for +ps: List<&2, Openapi.Mem()>
  {Openapi.own(exact, ps) == Openapi.typed.of(Openapi.bound(Openapi.bound(
    Openapi.drop.all(["nullable", "example", "xml", "externalDocs",
      "deprecated", "readOnly", "writeOnly"], ps), "minimum",
    "exclusiveMinimum"), "maximum", "exclusiveMaximum"), Openapi.lookup(ps,
    "type"), exact, Openapi.is_true(Openapi.value(ps, "nullable")))
    : List<&2, Openapi.Mem()>}

# LAW: a limit said to be exclusive has the exclusive one's name
law oas_bound_strict:
  for +ps: List<&2, Openapi.Mem()>
  for +limit: String
  for +strict: String
  for e: {Openapi.value(ps, strict) == Value.JBool{True{}} : Value.Json}
  {Openapi.bound(ps, limit, strict) == Openapi.rekey(Openapi.drop(ps, strict),
    limit, strict) : List<&2, Openapi.Mem()>}

# LAW: one said not to be keeps its own
law oas_bound_loose:
  for +ps: List<&2, Openapi.Mem()>
  for +limit: String
  for +strict: String
  for e: {Openapi.value(ps, strict) == Value.JBool{False{}} : Value.Json}
  {Openapi.bound(ps, limit, strict) == Openapi.drop(ps, strict)
    : List<&2, Openapi.Mem()>}

# LAW: with nothing said, or a limit there, the members are as they are
law oas_bound_other:
  for +ps: List<&2, Openapi.Mem()>
  for +limit: String
  for +strict: String
  for e: {Openapi.flag(Openapi.value(ps, strict)) == None{} : Maybe<&2, Bool>}
  {Openapi.bound(ps, limit, strict) == ps : List<&2, Openapi.Mem()>}

# LAW: a member of the name has the other name, in its place
law oas_rekey_hit:
  for +k2: String
  for val: Value.Json
  for rest: List<&2, Openapi.Mem()>
  for +key: String
  for +to: String
  for e: {String.eq(k2, key) == True{} : Bool}
  {Openapi.rekey((k2, val) <> rest, key, to) == (to, val) <> Openapi.rekey(rest,
    key, to) : List<&2, Openapi.Mem()>}

# LAW: any other is as it is
law oas_rekey_miss:
  for +k2: String
  for val: Value.Json
  for rest: List<&2, Openapi.Mem()>
  for +key: String
  for +to: String
  for e: {String.eq(k2, key) == False{} : Bool}
  {Openapi.rekey((k2, val) <> rest, key, to) == (k2, val) <> Openapi.rekey(rest,
    key, to) : List<&2, Openapi.Mem()>}

# LAW: a schema with no type keeps its members
law oas_typed_none:
  for ps: List<&2, Openapi.Mem()>
  for exact: Bool
  for nullable: Bool
  {Openapi.typed.of(ps, None{}, exact, nullable) == ps
    : List<&2, Openapi.Mem()>}

# LAW: a type is mapped in its place
law oas_typed:
  for ps: List<&2, Openapi.Mem()>
  for +typ: Value.Json
  {Openapi.typed.of(ps, Some{typ}, False{}, False{})
    == Openapi.put(ps, "type", Openapi.number(typ)) : List<&2, Openapi.Mem()>}

# LAW: an exact schema's is as it is
law oas_typed_exact:
  for ps: List<&2, Openapi.Mem()>
  for +typ: Value.Json
  {Openapi.typed.of(ps, Some{typ}, True{}, False{})
    == Openapi.put(ps, "type", typ) : List<&2, Openapi.Mem()>}

# LAW: and either admits null when nullable
law oas_typed_null:
  for ps: List<&2, Openapi.Mem()>
  for +typ: Value.Json
  for exact: Bool
  {Openapi.typed.of(ps, Some{typ}, exact, True{})
    == Openapi.put(ps, "type", Openapi.with.null(Openapi.typed.name(exact,
      typ))) : List<&2, Openapi.Mem()>}

# LAW: a type name admitting null is it and "null"
law oas_null_name:
  for +name: String
  {Openapi.with.null(Value.JStr{name})
    == Json.arr([Value.JStr{name}, Json.str("null")]) : Value.Json}

# LAW: a schema is its members mapped, then what they hold
law oas_shape:
  for +less: Nat
  for +pairs: Value.Json
  for +exact: Bool
  for +ps: List<&2, Openapi.Mem()>
  for e: {Openapi.own(exact, Openapi.members(Value.JObj{pairs})) == ps
    : List<&2, Openapi.Mem()>}
  {Openapi.shape(1n+less, Value.JObj{pairs}, Openapi.ASchema{exact})
    == Value.JObj{Openapi.shape(less, Openapi.cells(ps), Openapi.reading(exact,
      Openapi.value(ps, "type")))} : Value.Json}

# LAW: an object's properties and an array's items are as exact as it is,
# any other schema's exact
law oas_reading:
  for +exact: Bool
  for +typ: Value.Json
  {Openapi.reading(exact, typ) == Openapi.AMembers{Bool.or(exact, Bool.not(
    Openapi.is_str(typ, "object"))), Bool.or(exact, Bool.not(Openapi.is_str(typ,
    "array")))} : Openapi.Read}

# LAW: the schemas of `properties` are mapped
law oas_hold_properties:
  for +less: Nat
  for cs: Value.Json
  for rest: Value.Json
  for +props: Bool
  for +items: Bool
  {Openapi.shape(1n+less, Value.JPair{"properties", Value.JObj{cs}, rest},
    Openapi.AMembers{props, items}) == Value.JPair{"properties",
    Value.JObj{Openapi.shape(less, cs, Openapi.AProps{props})},
    Openapi.shape(1n+less, rest, Openapi.AMembers{props, items})}
    : Value.Json}

# LAW: so is the schema of `items`
law oas_hold_items:
  for +less: Nat
  for item: Value.Json
  for rest: Value.Json
  for +props: Bool
  for +items: Bool
  {Openapi.shape(1n+less, Value.JPair{"items", item, rest},
    Openapi.AMembers{props, items}) == Value.JPair{"items",
    Openapi.shape(less, item, Openapi.ASchema{items}), Openapi.shape(1n+less,
    rest, Openapi.AMembers{props, items})} : Value.Json}

# LAW: and that of `not`
law oas_hold_not:
  for +less: Nat
  for item: Value.Json
  for rest: Value.Json
  for +props: Bool
  for +items: Bool
  {Openapi.shape(1n+less, Value.JPair{"not", item, rest},
    Openapi.AMembers{props, items}) == Value.JPair{"not",
    Openapi.shape(less, item, Openapi.ASchema{True{}}), Openapi.shape(1n+less,
    rest, Openapi.AMembers{props, items})} : Value.Json}

# LAW: and that of `additionalProperties`
law oas_hold_additional:
  for +less: Nat
  for item: Value.Json
  for rest: Value.Json
  for +props: Bool
  for +items: Bool
  {Openapi.shape(1n+less, Value.JPair{"additionalProperties", item, rest},
    Openapi.AMembers{props, items}) == Value.JPair{"additionalProperties",
    Openapi.shape(less, item, Openapi.ASchema{True{}}), Openapi.shape(1n+less,
    rest, Openapi.AMembers{props, items})} : Value.Json}

# LAW: and every one of `allOf`
law oas_hold_all_of:
  for +less: Nat
  for cs: Value.Json
  for rest: Value.Json
  for +props: Bool
  for +items: Bool
  {Openapi.shape(1n+less, Value.JPair{"allOf", Value.JArr{cs}, rest},
    Openapi.AMembers{props, items}) == Value.JPair{"allOf",
    Value.JArr{Openapi.shape(less, cs, Openapi.AList{})},
    Openapi.shape(1n+less, rest, Openapi.AMembers{props, items})}
    : Value.Json}

# LAW: and every one of `anyOf`
law oas_hold_any_of:
  for +less: Nat
  for cs: Value.Json
  for rest: Value.Json
  for +props: Bool
  for +items: Bool
  {Openapi.shape(1n+less, Value.JPair{"anyOf", Value.JArr{cs}, rest},
    Openapi.AMembers{props, items}) == Value.JPair{"anyOf",
    Value.JArr{Openapi.shape(less, cs, Openapi.AList{})},
    Openapi.shape(1n+less, rest, Openapi.AMembers{props, items})}
    : Value.Json}

# LAW: and every one of `oneOf`
law oas_hold_one_of:
  for +less: Nat
  for cs: Value.Json
  for rest: Value.Json
  for +props: Bool
  for +items: Bool
  {Openapi.shape(1n+less, Value.JPair{"oneOf", Value.JArr{cs}, rest},
    Openapi.AMembers{props, items}) == Value.JPair{"oneOf",
    Value.JArr{Openapi.shape(less, cs, Openapi.AList{})},
    Openapi.shape(1n+less, rest, Openapi.AMembers{props, items})}
    : Value.Json}

# LAW: a member that holds no schema is as it is
law oas_hold_plain:
  for +less: Nat
  for +key: String
  for item: Value.Json
  for rest: Value.Json
  for +props: Bool
  for +items: Bool
  for e: {Openapi.holds(key) == Openapi.Plain{} : Openapi.Holds}
  {Openapi.shape(1n+less, Value.JPair{key, item, rest}, Openapi.AMembers{props,
    items}) == Value.JPair{key, item, Openapi.shape(1n+less, rest,
    Openapi.AMembers{props, items})} : Value.Json}

# LAW: which is any but those seven
law oas_holds_plain:
  for +key: String
  for ep: {String.eq(key, "properties") == False{} : Bool}
  for ei: {String.eq(key, "items") == False{} : Bool}
  for es: {List.contains(~String, ~String.eq, ["allOf", "anyOf", "oneOf"], key)
    == False{} : Bool}
  for eo: {List.contains(~String, ~String.eq, ["not", "additionalProperties"],
    key) == False{} : Bool}
  {Openapi.holds(key) == Openapi.Plain{} : Openapi.Holds}

# LAW: each schema of a list is mapped, in order
law oas_list_schema:
  for +less: Nat
  for item: Value.Json
  for rest: Value.Json
  {Openapi.shape(1n+less, Value.JCons{item, rest}, Openapi.AList{})
    == Value.JCons{Openapi.shape(less, item, Openapi.ASchema{True{}}),
      Openapi.shape(1n+less, rest, Openapi.AList{})} : Value.Json}

# LAW: and each of the properties, under its name
law oas_prop_schema:
  for +less: Nat
  for key: String
  for +cs: Value.Json
  for rest: Value.Json
  for +exact: Bool
  {Openapi.shape(1n+less, Value.JPair{key, Value.JObj{cs}, rest},
    Openapi.AProps{exact}) == Value.JPair{key, Openapi.shape(less,
    Value.JObj{cs}, Openapi.ASchema{exact}), Openapi.shape(1n+less, rest,
    Openapi.AProps{exact})} : Value.Json}

# LAW: a property's object schema is mapped
law oas_prop_map:
  for cs: Value.Json
  {Openapi.prop.of(Value.JObj{cs}) == Openapi.PMap{} : Openapi.Prop}

# LAW: a boolean schema is kept
law oas_prop_keep:
  for flag: Bool
  {Openapi.prop.of(Value.JBool{flag}) == Openapi.PKeep{} : Openapi.Prop}
