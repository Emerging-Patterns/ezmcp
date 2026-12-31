# ezmcp/src/openapi: an OpenAPI 3.0 or 3.1 document as an MCP tool table,
# and a tool call as the HTTP request it stands for, with no IO of its own.
# Every operation of the document's paths is one tool: its name is the
# operation's id, its arguments are the operation's parameters by name and
# its request body as `requestBody`. A call's arguments are checked against
# the tool's input schema, then filled into the path template, the query
# string and the header fields. The caller reads the document and sends the
# request: `run` is the steps of a call around the caller's `send`. Where the
# specifications leave a choice open, the choice is openapi-mcp-generator's
# (v4), so a server it generated keeps its tools. The OpenAPI guarantees under
# laws/ (laws/OperationsFromPaths.bend first) state what is guaranteed.
import Base
import ezjson@1.14.0.0/main.bend as Json
import ezjson@1.14.0.0/src/value.bend as Value
import ezhttp@0.59.0.0/src/http.bend as Http
import ezhttp@0.59.0.0/src/pct.bend as Pct
import ezhttp@0.59.0.0/src/qs.bend as Qs
import ./rpc.bend as Rpc
import ./server.bend as Server

# where a parameter goes (Parameter Object `in`); InNone for a location
# OpenAPI does not have
type Place is Data:
  InPath{}
  InQuery{}
  InHeader{}
  InCookie{}
  InNone{}

# a parameter a request is built from: its name and where it goes
type Param is Data:
  Param{name: String, place: Place}

# one operation as a tool: the tool's name, description and input schema,
# and what its calls are sent as: the method (upper case), the path
# template, the parameters, and the request body's media type ("" for none)
type Op is Data:
  Op{name: String, description: String, input: Value.Json, method: String,
    path: String, params: List<&2, Param>, media: String}

# the request a tool call stands for: a method, a target (the path and its
# query), the header fields and the body; or the path template when a
# template expression is still in it
type Call is Data:
  Send{method: String, target: String, headers: List<&2, Http.Header>,
    body: Maybe<&2, String>}
  Unfilled{path: String}

# --- searches ---

# true at a hit, else the rest of the search
def or.else(hit: Bool, rest: Unit -> Bool) -> Bool:
  match hit:
    case True{}:
      True{}
    case False{}:
      rest(Unit{})

# false at a miss, else the rest of the check
def and.then(ok: Bool, rest: Unit -> Bool) -> Bool:
  match ok:
    case True{}:
      rest(Unit{})
    case False{}:
      False{}

# --- object members ---

# an object member: its name and value, reusable
def Mem() -> Data:
  Sigma<&2, &2, String, _ => Value.Json>

# members as the cells of an object, in order
def cells(ps: List<&2, Mem()>) -> Value.Json:
  match ps:
    case []:
      Value.JNil{}
    case (key, val) <> rest:
      Value.JPair{key, val, cells(rest)}

# the object of members, in order
def object(ps: List<&2, Mem()>) -> Value.Json:
  Value.JObj{cells(ps)}

def members.go(cs: Value.Json) -> List<&2, Mem()>:
  match cs:
    case Value.JPair{key, val, rest}:
      (key, val) <> members.go(rest)
    case Value.JBind{src, +n, val, rest}:
      (Value.span.str(src, n, U32.is_zero(n)), val) <> members.go(rest)
    case other:
      []

# an object's members in order; none for any other value
def members(val: Value.Json) -> List<&2, Mem()>:
  match val:
    case Value.JObj{pairs}:
      members.go(pairs)
    case other:
      []

def put.at(
  hit: Bool,
  k2: String,
  v2: Value.Json,
  rest: List<&2, Mem()>,
  key: String,
  val: Value.Json,
  more: Unit -> List<&2, Mem()>
) -> List<&2, Mem()>:
  match hit:
    case True{}:
      (key, val) <> rest
    case False{}:
      (k2, v2) <> more(Unit{})

# members with `key` set to `val`: in the place of the first member of that
# name, else last, as a JavaScript assignment puts it
def put(ps: List<&2, Mem()>, +key: String, +val: Value.Json) -> List<&2, Mem()>:
  match ps:
    case []:
      [(key, val)]
    case (+k2, v2) <> +rest:
      put.at(String.eq(k2, key), k2, v2, rest, key, val, _u => put(rest, key, val))

def drop.at(
  hit: Bool,
  k2: String,
  v2: Value.Json,
  rest: List<&2, Mem()>
) -> List<&2, Mem()>:
  match hit:
    case True{}:
      rest
    case False{}:
      (k2, v2) <> rest

# members less every one named `key`, the rest in order
def drop(ps: List<&2, Mem()>, +key: String) -> List<&2, Mem()>:
  match ps:
    case []:
      []
    case (+k2, v2) <> rest:
      drop.at(String.eq(k2, key), k2, v2, drop(rest, key))

# whether members have one named `key`
def named(ps: List<&2, Mem()>, +key: String) -> Bool:
  match ps:
    case []:
      False{}
    case (+k2, _v) <> rest:
      or.else(String.eq(k2, key), _u => named(rest, key))

def lookup.at(
  hit: Bool,
  val: Value.Json,
  more: Unit -> Maybe<&2, Value.Json>
) -> Maybe<&2, Value.Json>:
  match hit:
    case True{}:
      Some{val}
    case False{}:
      more(Unit{})

# the value of the first member named `key`
def lookup(ps: List<&2, Mem()>, +key: String) -> Maybe<&2, Value.Json>:
  match ps:
    case []:
      None{}
    case (k2, val) <> rest:
      lookup.at(String.eq(k2, key), val, _u => lookup(rest, key))

# a member's value, null when there is none
def value(ps: List<&2, Mem()>, key: String) -> Value.Json:
  Maybe.default(&2, Value.Json, lookup(ps, key), Json.null())

# --- JSON values as JavaScript reads them ---

# a string when it is not empty, as JavaScript's `||` takes it
def full(text: Maybe<&2, String>) -> Maybe<&2, String>:
  match text:
    case None{}:
      None{}
    case Some{+str}:
      Bool.pick(Maybe<&2, String>, String.is_empty(str), None{}, Some{str})

# the first of two maybe strings that is there
def first(lead: Maybe<&2, String>, next: Maybe<&2, String>) -> Maybe<&2, String>:
  match lead:
    case Some{str}:
      Some{str}
    case None{}:
      next

# whether a value is JSON true
def is_true(val: Value.Json) -> Bool:
  match val:
    case Value.JBool{flag}:
      flag
    case other:
      False{}

# whether a value is JSON null
def is_null(val: Value.Json) -> Bool:
  match val:
    case Value.JNull{}:
      True{}
    case other:
      False{}

def is_str.of(text: Maybe<&2, String>, +str: String) -> Bool:
  match text:
    case None{}:
      False{}
    case Some{got}:
      String.eq(got, str)

# whether a value is the string `str`
def is_str(val: Value.Json, +str: String) -> Bool:
  is_str.of(Json.as_str(val), str)

# a member's string, "" when it is not one
def str.at(val: Value.Json, key: String) -> String:
  Maybe.default(&2, String, Json.as_str(Json.get(val, key)), "")

# --- references (Reference Object, RFC 6901) ---

def token.go(cs: String) -> String:
  match cs:
    case SNil{}:
      SNil{}
    case SCon{'~', SCon{'1', rest}}:
      SCon{'/', token.go(rest)}
    case SCon{'~', SCon{'0', rest}}:
      SCon{'~', token.go(rest)}
    case SCon{ch, rest}:
      SCon{ch, token.go(rest)}

# one reference token decoded: `~1` as `/` and `~0` as `~` (RFC 6901 §4)
def token(text: String) -> String:
  token.go(text)

def nth.at(
  hit: Bool,
  one: Value.Json,
  more: Unit -> Maybe<&2, Value.Json>
) -> Maybe<&2, Value.Json>:
  match hit:
    case True{}:
      Some{one}
    case False{}:
      more(Unit{})

# the item whose index is written `key`, the first one's being `n`: in
# digits with no leading zero, as `Nat.show` writes it (RFC 6901 §4)
def nth(
  items: List<&2, Value.Json>,
  +n: Nat,
  +key: String
) -> Maybe<&2, Value.Json>:
  match items:
    case []:
      None{}
    case one <> +rest:
      nth.at(String.eq(Nat.show(n), key), one, _u => nth(rest, 1n+n, key))

def member.at(has: Bool, val: Value.Json) -> Maybe<&2, Value.Json>:
  match has:
    case True{}:
      Some{val}
    case False{}:
      None{}

def step.at(array: Bool, +val: Value.Json, +key: String) -> Maybe<&2, Value.Json>:
  match array:
    case True{}:
      nth(Json.items(val), 0n, key)
    case False{}:
      member.at(Json.has(val, key), Json.get(val, key))

# what a decoded pointer token names in a value: an array's item by its
# index, else an object's member by its name
def step(+val: Value.Json, +key: String) -> Maybe<&2, Value.Json>:
  step.at(Json.is_arr(val), val, key)

def walk.on(
  next: Maybe<&2, Value.Json>,
  more: Value.Json -> Maybe<&2, Value.Json>
) -> Maybe<&2, Value.Json>:
  match next:
    case None{}:
      None{}
    case Some{got}:
      more(got)

# the value at a pointer's tokens, each a `step` from the last, or none
# when a token names nothing
def walk(toks: List<&2, String>, +val: Value.Json) -> Maybe<&2, Value.Json>:
  match toks:
    case []:
      Some{val}
    case tok <> rest:
      walk.on(step(val, token(tok)), got => walk(rest, got))

def resolve.at(local: Bool, +doc: Value.Json, ref: String) -> Maybe<&2, Value.Json>:
  match local:
    case True{}:
      walk(String.split(Qs.unquote(String.drop(ref, 2n)), '/'), doc)
    case False{}:
      None{}

# what a local reference (`#/` and a JSON Pointer, percent-encoded as a URI's
# fragment is) points to in the document; none for a reference that is not
# local or points to nothing
def resolve(+doc: Value.Json, +ref: String) -> Maybe<&2, Value.Json>:
  resolve.at(String.starts_with(ref, "#/"), doc, ref)

# a `$ref` member's string, when the cells have one
def ref.of(pairs: Value.Json) -> Maybe<&2, String>:
  Json.as_str(Value.find(pairs, "$ref"))

# whether a reference is one being followed already
def seen(refs: List<&2, String>, +ref: String) -> Bool:
  match refs:
    case []:
      False{}
    case +got <> rest:
      or.else(String.eq(got, ref), _u => seen(rest, ref))

def merge.one(
  hit: Bool,
  +sib: List<&2, Mem()>,
  key: String,
  val: Value.Json
) -> List<&2, Mem()>:
  match hit:
    case True{}:
      sib
    case False{}:
      List.append(&2, Mem(), sib, [(key, val)])

def merge.add(ts: List<&2, Mem()>, +sib: List<&2, Mem()>) -> List<&2, Mem()>:
  match ts:
    case []:
      sib
    case (+key, val) <> rest:
      merge.add(rest, merge.one(named(sib, key), sib, key, val))

def merge.of(empty: Bool, sib: List<&2, Mem()>, +target: Value.Json) -> Value.Json:
  match empty:
    case True{}:
      target
    case False{}:
      object(merge.add(members(target), sib))

# a reference's target with the reference object's other members: the
# target itself when there are none; else those members first, then the
# target's members they do not name (Reference Object: a sibling
# `description` overrides the target's)
def merge(+sib: List<&2, Mem()>, +target: Value.Json) -> Value.Json:
  merge.of(List.is_empty(&2, Mem(), sib), sib, target)

# the schema a reference cycle stands for
def cyclic() -> Value.Json:
  Json.obj([("type", Json.str("object"))])

def deref.found(
  found: Maybe<&2, Value.Json>,
  plain: Unit -> Value.Json,
  follow: Value.Json -> Value.Json
) -> Value.Json:
  match found:
    case None{}:
      plain(Unit{})
    case Some{target}:
      merge(drop(members(plain(Unit{})), "$ref"), follow(target))

def deref.ref(
  cycle: Bool,
  +ref: String,
  +doc: Value.Json,
  plain: Unit -> Value.Json,
  follow: String -> Value.Json -> Value.Json
) -> Value.Json:
  match cycle:
    case True{}:
      cyclic()
    case False{}:
      deref.found(resolve(doc, ref), plain, follow(ref))

def deref.obj(
  ref: Maybe<&2, String>,
  +doc: Value.Json,
  +refs: List<&2, String>,
  plain: Unit -> Value.Json,
  follow: String -> Value.Json -> Value.Json
) -> Value.Json:
  match ref:
    case None{}:
      plain(Unit{})
    case Some{+got}:
      deref.ref(seen(refs, got), got, doc, plain, follow)

# a value with every local reference in it replaced by its target, merged
# with the reference object's other members (`merge`); a reference to one
# of `refs`, the references being followed, is a cycle (`cyclic`), and one
# that does not resolve is left as it is. `fuel` bounds how deep values and
# references nest
def deref(
  fuel: Nat,
  val: Value.Json,
  +doc: Value.Json,
  +refs: List<&2, String>
) -> Value.Json:
  match fuel:
    case 0n:
      val
    case 1n+(+less):
      match val:
        case Value.JObj{+pairs}:
          deref.obj(ref.of(pairs), doc, refs,
            _u => Value.JObj{deref(1n+less, pairs, doc, refs)},
            ref => target => deref(less, target, doc, ref <> refs))
        case Value.JArr{items}:
          Value.JArr{deref(1n+less, items, doc, refs)}
        case Value.JCons{head, tail}:
          Value.JCons{deref(1n+less, head, doc, refs),
            deref(1n+less, tail, doc, refs)}
        case Value.JPair{key, item, rest}:
          Value.JPair{key, deref(1n+less, item, doc, refs),
            deref(1n+less, rest, doc, refs)}
        case Value.JBind{src, n, item, rest}:
          Value.JBind{src, n, deref(1n+less, item, doc, refs),
            deref(1n+less, rest, doc, refs)}
        case other:
          other

# how deep a value's references and schemas may nest before the rest is
# left as it is
def depth() -> Nat:
  64n

# a value of the document with its local references followed
def dereferenced(+doc: Value.Json, val: Value.Json) -> Value.Json:
  deref(depth(), val, doc, [])

# whether a Parameter Object has a name: a non-empty string
def has_name(val: Value.Json) -> Bool:
  Maybe.is_some(&2, String, full(Json.as_str(Json.get(val, "name"))))

def kept.at(ok: Bool, raw: Value.Json, got: Value.Json) -> Value.Json:
  match ok:
    case True{}:
      got
    case False{}:
      raw

# parameters with their references followed, each that then has no name
# as it was
def kept(
  raws: List<&2, Value.Json>,
  gots: List<&2, Value.Json>
) -> List<&2, Value.Json>:
  match raws gots:
    case Nil{} all:
      all
    case Con{_raw, _rest} Nil{}:
      []
    case Con{raw, rest} Con{+got, more}:
      kept.at(has_name(got), raw, got) <> kept(rest, more)

# the parameters of a Path Item or an operation, their references followed;
# a reference that leads to no parameter stays, for `lost`
def parameters(+doc: Value.Json, +holder: Value.Json) -> List<&2, Value.Json>:
  +raw = Json.get(holder, "parameters")
  kept(Json.items(raw), Json.items(dereferenced(doc, raw)))

def lost.one(found: Bool, ref: Maybe<&2, String>) -> List<&2, String>:
  match found ref:
    case False{} Some{got}:
      [got]
    case _found _ref:
      []

# the references of the parameters that have no name but a `$ref`
def lost(ps: List<&2, Value.Json>) -> List<&2, String>:
  match ps:
    case []:
      []
    case +one <> rest:
      List.append(&2, String, lost.one(has_name(one), Json.as_str(Json.get(one,
        "$ref"))), lost(rest))

# a request body's reference when what it leads to, `rb`, has no content
def lost.body(raw: Value.Json, rb: Value.Json) -> List<&2, String>:
  lost.one(Json.is_obj(Json.get(rb, "content")), Json.as_str(Json.get(raw,
    "$ref")))

# --- schemas (Schema Object) ---

# the OpenAPI 3.0 fields of a Schema Object that are not JSON Schema, which
# an input schema leaves out
def extras() -> List<&2, String>:
  ["nullable", "example", "xml", "externalDocs", "deprecated", "readOnly",
    "writeOnly"]

# members less every one named by `keys`
def drop.all(keys: List<&2, String>, ps: List<&2, Mem()>) -> List<&2, Mem()>:
  match keys:
    case []:
      ps
    case key <> rest:
      drop.all(rest, drop(ps, key))

# `integer` as JSON Schema's `number`, any other type as it is
def number(+typ: Value.Json) -> Value.Json:
  Bool.pick(Value.Json, is_str(typ, "integer"), Json.str("number"), typ)

def with.null.arr(has: Bool, +items: List<&2, Value.Json>) -> Value.Json:
  match has:
    case True{}:
      Json.arr(items)
    case False{}:
      Json.arr(List.append(&2, Value.Json, items, [Json.str("null")]))

def any.null(items: List<&2, Value.Json>) -> Bool:
  match items:
    case []:
      False{}
    case item <> rest:
      or.else(is_str(item, "null"), _u => any.null(rest))

# a type that also admits null (OpenAPI 3.0 `nullable`): a type name as an
# array of it and "null", an array of names with "null" added when it lacks
# it, anything else as it is
def with.null(typ: Value.Json) -> Value.Json:
  match typ:
    case Value.JStr{str}:
      Json.arr([Value.JStr{str}, Json.str("null")])
    case Value.JSpan{src, +n}:
      Json.arr([Value.JSpan{src, n}, Json.str("null")])
    case Value.JArr{+cs}:
      with.null.arr(any.null(Json.items(Value.JArr{cs})),
        Json.items(Value.JArr{cs}))
    case other:
      other

# a type as an input schema has it: as it is, or `integer` as `number`
def typed.name(exact: Bool, +typ: Value.Json) -> Value.Json:
  match exact:
    case True{}:
      typ
    case False{}:
      number(typ)

def typed.null(nullable: Bool, +typ: Value.Json) -> Value.Json:
  match nullable:
    case True{}:
      with.null(typ)
    case False{}:
      typ

def typed.of(
  ps: List<&2, Mem()>,
  typ: Maybe<&2, Value.Json>,
  exact: Bool,
  nullable: Bool
) -> List<&2, Mem()>:
  match typ:
    case None{}:
      ps
    case Some{+got}:
      put(ps, "type", typed.null(nullable, typed.name(exact, got)))

def rekey.at(hit: Bool, key: String, to: String) -> String:
  match hit:
    case True{}:
      to
    case False{}:
      key

# members with every one named `key` named `to`
def rekey(ps: List<&2, Mem()>, +key: String, +to: String) -> List<&2, Mem()>:
  match ps:
    case []:
      []
    case (+k2, val) <> rest:
      (rekey.at(String.eq(k2, key), k2, to), val) <> rekey(rest, key, to)

# a JSON boolean, none for any other value
def flag(val: Value.Json) -> Maybe<&2, Bool>:
  match val:
    case Value.JBool{got}:
      Some{got}
    case other:
      None{}

def bound.at(
  is_strict: Maybe<&2, Bool>,
  ps: List<&2, Mem()>,
  +limit: String,
  +strict: String
) -> List<&2, Mem()>:
  match is_strict:
    case None{}:
      ps
    case Some{True{}}:
      rekey(drop(ps, strict), limit, strict)
    case Some{False{}}:
      drop(ps, strict)

# members with a `limit` (`minimum`) that a boolean `strict`
# (`exclusiveMinimum`) says to be exclusive or not, as OpenAPI 3.0 has it,
# as JSON Schema has it: the limit under the name `strict` when that is
# true, under its own when it is false. A `strict` that is no boolean is
# JSON Schema's already
def bound(+ps: List<&2, Mem()>, +limit: String, +strict: String) -> List<&2, Mem()>:
  bound.at(flag(value(ps, strict)), ps, limit, strict)

# a schema's own members as an input schema has them: the OpenAPI 3.0
# extras left out, an exclusive limit as JSON Schema has it (`bound`),
# `integer` as `number` unless `exact`, and `nullable` true adding null to
# an explicit type, every other member as it is, in order
def own(exact: Bool, +ps: List<&2, Mem()>) -> List<&2, Mem()>:
  typed.of(bound(bound(drop.all(extras(), ps), "minimum", "exclusiveMinimum"),
    "maximum", "exclusiveMaximum"), lookup(ps, "type"), exact,
    is_true(value(ps, "nullable")))

# whether a property's value is a schema to map, kept as it is, or left out
type Prop is Data:
  PMap{}
  PKeep{}
  PDrop{}

def prop.of(val: Value.Json) -> Prop:
  match val:
    case Value.JObj{_c}:
      PMap{}
    case Value.JBool{_b}:
      PKeep{}
    case other:
      PDrop{}

def prop.put(
  kind: Prop,
  key: String,
  +val: Value.Json,
  go: Value.Json -> Value.Json,
  rest: Value.Json
) -> Value.Json:
  match kind:
    case PMap{}:
      Value.JPair{key, go(val), rest}
    case PKeep{}:
      Value.JPair{key, val, rest}
    case PDrop{}:
      rest

# what a schema's member holds: its properties' schemas by name, its items'
# schema, another schema, a list of schemas, or no schema
type Holds is Data:
  Props{}
  Items{}
  One{}
  Several{}
  Plain{}

# what the member of a name holds, in OpenAPI 3.0's Schema Object
def holds(+key: String) -> Holds:
  Bool.pick(Holds, String.eq(key, "properties"), Props{},
    Bool.pick(Holds, String.eq(key, "items"), Items{},
      Bool.pick(Holds, List.contains(~String, ~String.eq, ["allOf", "anyOf",
        "oneOf"], key), Several{}, Bool.pick(Holds, List.contains(~String,
        ~String.eq, ["not", "additionalProperties"], key), One{}, Plain{}))))

# what `shape` reads its value as: a schema; the members of one, and whether
# its properties and its items are `exact`; the members of a properties
# object; or the items of a list of schemas. A schema that is `exact` keeps
# the type `integer`
type Read is Data:
  ASchema{exact: Bool}
  AMembers{props: Bool, items: Bool}
  AProps{exact: Bool}
  AList{}

def held.props(val: Value.Json, props: Value.Json -> Value.Json) -> Value.Json:
  match val:
    case Value.JObj{cs}:
      Value.JObj{props(cs)}
    case other:
      other

def held.list(val: Value.Json, list: Value.Json -> Value.Json) -> Value.Json:
  match val:
    case Value.JArr{cs}:
      Value.JArr{list(cs)}
    case other:
      other

# what a member holds, mapped by the way that fits it: `props` over the
# cells of an object, `list` over those of an array, `items` and `one` over
# the value itself
def held(
  what: Holds,
  val: Value.Json,
  props: Value.Json -> Value.Json,
  items: Value.Json -> Value.Json,
  one: Value.Json -> Value.Json,
  list: Value.Json -> Value.Json
) -> Value.Json:
  match what:
    case Props{}:
      held.props(val, props)
    case Items{}:
      items(val)
    case One{}:
      one(val)
    case Several{}:
      held.list(val, list)
    case Plain{}:
      val

# how a schema's members are read: the properties of the type "object" and
# the items of the type "array" are as exact as it is, any others exact
def reading(+exact: Bool, +typ: Value.Json) -> Read:
  AMembers{Bool.or(exact, Bool.not(is_str(typ, "object"))),
    Bool.or(exact, Bool.not(is_str(typ, "array")))}

# a schema as an input schema (`own`), every schema its members hold
# (`holds`) mapped the same way; or the parts of one (`Read`). In a
# properties object a boolean is kept, and any other value that is no
# schema left out. `exact` is for what openapi-mcp-generator does not map,
# so `integer` there stays. `fuel` bounds how deep schemas nest
def shape(fuel: Nat, val: Value.Json, read: Read) -> Value.Json:
  match fuel:
    case 0n:
      val
    case 1n+(+less):
      match val read:
        case Value.JObj{pairs} ASchema{+exact}:
          +ps = own(exact, members(Value.JObj{pairs}))
          Value.JObj{shape(less, cells(ps), reading(exact, value(ps, "type")))}
        case Value.JPair{+key, item, rest} AMembers{+props, +items}:
          Value.JPair{key, held(holds(key), item,
            cs => shape(less, cs, AProps{props}),
            got => shape(less, got, ASchema{items}),
            got => shape(less, got, ASchema{True{}}),
            cs => shape(less, cs, AList{})),
            shape(1n+less, rest, AMembers{props, items})}
        case Value.JPair{key, +item, rest} AProps{+exact}:
          prop.put(prop.of(item), key, item,
            got => shape(less, got, ASchema{exact}),
            shape(1n+less, rest, AProps{exact}))
        case Value.JBind{src, +n, +item, rest} AProps{+exact}:
          prop.put(prop.of(item), Value.span.str(src, n, U32.is_zero(n)), item,
            got => shape(less, got, ASchema{exact}),
            shape(1n+less, rest, AProps{exact}))
        case Value.JCons{item, rest} AList{}:
          Value.JCons{shape(less, item, ASchema{True{}}),
            shape(1n+less, rest, AList{})}
        case _other AProps{_exact}:
          Value.JNil{}
        case other _read:
          other

# how deep schemas are mapped: three levels of `fuel` for each at most
def nesting() -> Nat:
  192n

# a Schema Object as the JSON Schema of an input
def schema(val: Value.Json) -> Value.Json:
  shape(nesting(), val, ASchema{False{}})

# --- names (Operation Object operationId) ---

# whether a character may stand in a tool name: an ASCII letter or digit,
# `_` or `-`
def name.ok(+cp: U32) -> Bool:
  Bool.or(Bool.and(U32.is_le(65, cp), U32.is_le(cp, 90)),
    Bool.or(Bool.and(U32.is_le(97, cp), U32.is_le(cp, 122)),
      Bool.or(Bool.and(U32.is_le(48, cp), U32.is_le(cp, 57)),
        Bool.or(U32.is_eq(cp, 95), U32.is_eq(cp, 45)))))

def name.char(ok: Bool, +cp: U32) -> Char:
  match ok:
    case True{}:
      Chr{cp}
    case False{}:
      '_'

# a string as a tool name: each character that may not stand in one
# (`name.ok`) as `_`, one for one
def sanitize(text: String) -> String:
  match text:
    case SNil{}:
      SNil{}
    case SCon{Chr{+cp}, rest}:
      SCon{name.char(name.ok(cp), cp), sanitize(rest)}

def title.go(cs: String) -> String:
  match cs:
    case SNil{}:
      SNil{}
    case SCon{'-', SCon{ch, rest}}:
      SCon{Char.to_upper(ch), title.go(rest)}
    case SCon{'_', SCon{ch, rest}}:
      SCon{Char.to_upper(ch), title.go(rest)}
    case SCon{'/', SCon{ch, rest}}:
      SCon{Char.to_upper(ch), title.go(rest)}
    case SCon{ch, rest}:
      SCon{ch, title.go(rest)}

# a string with its first character in upper case
def capital(text: String) -> String:
  match text:
    case SNil{}:
      SNil{}
    case SCon{ch, rest}:
      SCon{Char.to_upper(ch), rest}

def strip.lead.at(hit: Bool, ch: Char, rest: String) -> String:
  match hit:
    case True{}:
      rest
    case False{}:
      SCon{ch, rest}

def strip.lead(text: String, +want: Char) -> String:
  match text:
    case SNil{}:
      SNil{}
    case SCon{+ch, rest}:
      strip.lead.at(Char.is_eq(ch, want), ch, rest)

# a path segment in title case, as openapi-mcp-generator writes one: lower
# case, each `-`, `_` or `/` and the character after it as that character
# in upper case, less a leading `{` and a trailing `}`, the first character
# in upper case
def title(text: String) -> String:
  capital(String.reverse(strip.lead(String.reverse(
    strip.lead(title.go(String.to_lower(text)), '{')), '}')))

# whether a path segment is a template expression, `{` to `}`
def is_param(+part: String) -> Bool:
  Bool.and(String.starts_with(part, "{"), String.ends_with(part, "}"))

def segments.at(
  empty: Bool,
  part: String,
  rest: List<&2, String>
) -> List<&2, String>:
  match empty:
    case True{}:
      rest
    case False{}:
      part <> rest

# the pieces of a split path that are not empty
def segments(parts: List<&2, String>) -> List<&2, String>:
  match parts:
    case []:
      []
    case +part <> rest:
      segments.at(String.is_empty(part), part, segments(rest))

def gen.param(last: Bool, +part: String) -> String:
  match last:
    case True{}:
      "By" ++ title(part)
    case False{}:
      ""

def gen.part(param: Bool, +part: String, last: Bool) -> String:
  match param:
    case True{}:
      gen.param(last, part)
    case False{}:
      title(part)

def gen.parts(parts: List<&2, String>) -> String:
  match parts:
    case []:
      ""
    case +part <> +rest:
      gen.part(is_param(part), part, List.is_empty(&2, String, rest)) ++
        gen.parts(rest)

def gen.root(bare: Bool, +name: String) -> String:
  match bare:
    case True{}:
      name ++ "Root"
    case False{}:
      name

# an operation id made from the method and the path, for an operation with
# none, as openapi-mcp-generator makes it: the method, each path segment in
# title case, a parameter segment only when it is the last and then after
# "By", "Root" when there are no segments, the first letter in upper case
def generated(+method: String, path: String) -> String:
  +name = String.to_lower(method) ++ gen.parts(segments(String.split(path, '/')))
  capital(gen.root(String.eq(name, String.to_lower(method)), name))

# a tool's name: the operation's id when it is a non-empty string, else one
# made from the method and path (`generated`), as a tool name (`sanitize`)
def name.of(id: Maybe<&2, String>, +method: String, path: String) -> String:
  sanitize(Maybe.default(&2, String, full(id), generated(method, path)))

# a tool's description: the operation's description, else its summary,
# each when it is a non-empty string, else the method and path it runs
def describe(
  desc: Maybe<&2, String>,
  summary: Maybe<&2, String>,
  +method: String,
  path: String
) -> String:
  Maybe.default(&2, String, first(full(desc), full(summary)),
    "Executes " ++ String.to_upper(method) ++ " " ++ path)

# a tool's description and, when there are any, the references that lead to
# no parameter or body, so that what is not in the input is not missing in
# silence
def noted(text: String, refs: List<&2, String>) -> String:
  match refs:
    case []:
      text
    case one <> rest:
      text ++ "\n\nMissing from the input: the OpenAPI document has no "
        ++ "parameter or body at " ++ String.join(one <> rest, ", ")

# --- parameters (Parameter Object) ---

# whether two Parameter Objects are one parameter: the same name and the
# same location
def same(+left: Value.Json, +right: Value.Json) -> Bool:
  Bool.and(String.eq(str.at(left, "name"), str.at(right, "name")),
    String.eq(str.at(left, "in"), str.at(right, "in")))

def params.put.at(
  hit: Bool,
  old: Value.Json,
  rest: List<&2, Value.Json>,
  new: Value.Json,
  more: Unit -> List<&2, Value.Json>
) -> List<&2, Value.Json>:
  match hit:
    case True{}:
      new <> rest
    case False{}:
      old <> more(Unit{})

# parameters with `new` in the place of the first that is the same
# parameter (`same`), else last
def params.put(ps: List<&2, Value.Json>, +new: Value.Json) -> List<&2, Value.Json>:
  match ps:
    case []:
      [new]
    case +old <> +rest:
      params.put.at(same(old, new), old, rest, new, _u => params.put(rest, new))

# a Path Item's parameters `ps`, each of its operation's `ops` in turn put
# in them (`params.put`)
def params.merge(
  ops: List<&2, Value.Json>,
  ps: List<&2, Value.Json>
) -> List<&2, Value.Json>:
  match ops:
    case []:
      ps
    case one <> rest:
      params.merge(rest, params.put(ps, one))

# whether a header field is one a parameter has no say in: `Accept`,
# `Content-Type` or `Authorization`, in letters of either case
def reserved(name: String) -> Bool:
  List.contains(~String, ~String.eq, ["accept", "content-type",
    "authorization"], String.to_lower(name))

# whether a Parameter Object is one to ignore: a header parameter of a
# `reserved` name
def ignored(+one: Value.Json) -> Bool:
  Bool.and(String.eq(str.at(one, "in"), "header"), reserved(str.at(one,
    "name")))

def usable.at(skip: Bool, one: Value.Json, rest: List<&2, Value.Json>) -> List<&2, Value.Json>:
  match skip:
    case True{}:
      rest
    case False{}:
      one <> rest

# parameters less the ones to ignore (`ignored`), in order
def usable(ps: List<&2, Value.Json>) -> List<&2, Value.Json>:
  match ps:
    case []:
      []
    case +one <> rest:
      usable.at(ignored(one), one, usable(rest))

# where a parameter goes, from its `in`
def place(+loc: String) -> Place:
  Bool.pick(Place, String.eq(loc, "path"), InPath{},
    Bool.pick(Place, String.eq(loc, "query"), InQuery{},
      Bool.pick(Place, String.eq(loc, "header"), InHeader{},
        Bool.pick(Place, String.eq(loc, "cookie"), InCookie{}, InNone{}))))

def param.of(name: Maybe<&2, String>, +loc: String) -> List<&2, Param>:
  match name:
    case None{}:
      []
    case Some{got}:
      [Param{got, place(loc)}]

# the parameters a request is built from: each with a non-empty name, and
# where it goes
def params.of(ps: List<&2, Value.Json>) -> List<&2, Param>:
  match ps:
    case []:
      []
    case +one <> rest:
      List.append(&2, Param, param.of(full(Json.as_str(Json.get(one, "name"))),
        str.at(one, "in")), params.of(rest))

# --- the input schema ---

# an input schema being built: its properties and its required names
type In is Data:
  In{props: List<&2, Mem()>, req: List<&2, String>}

def described.at(is_obj: Bool, +val: Value.Json, desc: String) -> Value.Json:
  match is_obj:
    case True{}:
      object(put(members(val), "description", Json.str(desc)))
    case False{}:
      val

# a schema with its description set to `desc`, in its place or last, when
# it is an object and there is one to set
def described(+val: Value.Json, desc: Maybe<&2, String>) -> Value.Json:
  match desc:
    case None{}:
      val
    case Some{got}:
      described.at(Json.is_obj(val), val, got)

# `name` added to the end of the required names when `want`
def need(req: List<&2, String>, name: String, want: Bool) -> List<&2, String>:
  match want:
    case True{}:
      List.append(&2, String, req, [name])
    case False{}:
      req

# whether a value stands as a schema: an object or `true`
def schema.ok(val: Value.Json) -> Bool:
  match val:
    case Value.JObj{_c}:
      True{}
    case Value.JBool{flag}:
      flag
    case other:
      False{}

def property.at(is_obj: Bool, val: Value.Json) -> Value.Json:
  match is_obj:
    case True{}:
      val
    case False{}:
      object([])

# a schema as an input property's: an object as it is, anything else `{}`.
# A tool's `inputSchema` has only objects for properties; `true` allows any
# value, as `{}` does, and a body with no schema says nothing of its value
def property(+val: Value.Json) -> Value.Json:
  property.at(Json.is_obj(val), val)

def input.param.put(+name: String, +one: Value.Json, st: In) -> In:
  match st:
    case In{props, req}:
      In{put(props, name, described(property(schema(Json.get(one, "schema"))),
        full(Json.as_str(Json.get(one, "description"))))),
        need(req, name, is_true(Json.get(one, "required")))}

# a parameter as an input property: one with a name and a schema is the
# property of that name, its schema mapped (`schema`, `property`) and
# described by the parameter's description when that is a non-empty string,
# and required when the parameter is; any other leaves the input as it is
def input.param.of(
  name: Maybe<&2, String>,
  ok: Bool,
  +one: Value.Json,
  st: In
) -> In:
  match name ok:
    case Some{+got} True{}:
      input.param.put(got, one, st)
    case _n _ok:
      st

def input.param(+one: Value.Json, st: In) -> In:
  input.param.of(full(Json.as_str(Json.get(one, "name"))),
    schema.ok(Json.get(one, "schema")), one, st)

def input.params(ps: List<&2, Value.Json>, st: In) -> In:
  match ps:
    case []:
      st
    case one <> rest:
      input.params(rest, input.param(one, st))

def media.first(ms: List<&2, Mem()>) -> String:
  match ms:
    case []:
      ""
    case (key, _v) <> _rest:
      key

def media.at(json: Bool, +content: Value.Json) -> String:
  match json:
    case True{}:
      "application/json"
    case False{}:
      media.first(members(content))

# a request body's media type: application/json when its content has a
# schema for it, else the first media type of its content, else none ("")
def media(+content: Value.Json) -> String:
  media.at(schema.ok(Json.get(Json.get(content, "application/json"), "schema")),
    content)

def body.json(+rb: Value.Json) -> Value.Json:
  +bs = property(schema(Json.get(Json.get(Json.get(rb, "content"),
    "application/json"), "schema")))
  described(bs, first(full(Json.as_str(Json.get(rb, "description"))),
    first(full(Json.as_str(Json.get(bs, "description"))),
      Some{"The JSON request body."})))

def body.text(+rb: Value.Json, mt: String) -> Value.Json:
  Json.obj([("type", Json.str("string")), ("description", Json.str(
    Maybe.default(&2, String, full(Json.as_str(Json.get(rb, "description"))),
      "Request body (content type: " ++ mt ++ ")")))])

def body.schema(json: Bool, +rb: Value.Json, mt: String) -> Value.Json:
  match json:
    case True{}:
      body.json(rb)
    case False{}:
      body.text(rb, mt)

def input.body.of(+rb: Value.Json, +mt: String, st: In) -> In:
  match st:
    case In{props, req}:
      In{put(props, "requestBody",
        body.schema(String.eq(mt, "application/json"), rb, mt)),
        need(req, "requestBody", is_true(Json.get(rb, "required")))}

def input.body.at(none: Bool, +rb: Value.Json, +mt: String, st: In) -> In:
  match none:
    case True{}:
      st
    case False{}:
      input.body.of(rb, mt, st)

# a Request Body Object as the `requestBody` property, with its media type
# `mt` (`media`): application/json's schema, mapped (any value when it has
# none, `property`) and described by the body's description, else the
# schema's, else "The JSON request body.";
# for another media type a string; required when the body is. A body of
# no media type adds nothing
def input.body(+rb: Value.Json, +mt: String, st: In) -> In:
  input.body.at(String.is_empty(mt), rb, mt, st)

# strings as JSON strings
def strs(xs: List<&2, String>) -> List<&2, Value.Json>:
  match xs:
    case []:
      []
    case str <> rest:
      Json.str(str) <> strs(rest)

# the `required` member of an input schema, none for no names
def required(req: List<&2, String>) -> List<&2, Mem()>:
  match req:
    case []:
      []
    case one <> rest:
      [("required", Json.arr(strs(one <> rest)))]

# the input schema built: an object schema of the properties, with the
# required names when there are any
def input.of(st: In) -> Value.Json:
  match st:
    case In{props, req}:
      object(List.append(&2, Mem(), [("type", Json.str("object")),
        ("properties", object(props))], required(req)))

# --- operations (Paths Object, Path Item Object, Operation Object) ---

# the methods a Path Item may have an operation for, in the order their
# tools are listed
def methods() -> List<&2, String>:
  ["get", "put", "post", "delete", "options", "head", "patch", "trace"]

# a request body's media type, "" for none
def media.of(+rb: Value.Json, has: Bool) -> String:
  match has:
    case True{}:
      media(Json.get(rb, "content"))
    case False{}:
      ""

# one operation of a Path Item at `path`, `oper` its Operation Object, its
# references followed in `doc`, after the Path Item's parameters `ips`
def op(
  +doc: Value.Json,
  +path: String,
  +method: String,
  +ips: List<&2, Value.Json>,
  +oper: Value.Json
) -> Op:
  +own = parameters(doc, oper)
  +ps = usable(params.merge(own, ips))
  +body = Json.get(oper, "requestBody")
  +rb = dereferenced(doc, body)
  +mt = media.of(rb, Json.is_obj(rb))
  Op{name.of(Json.as_str(Json.get(oper, "operationId")), method, path),
    noted(describe(Json.as_str(Json.get(oper, "description")),
      Json.as_str(Json.get(oper, "summary")), method, path),
      List.append(&2, String, lost(ips), List.append(&2, String, lost(own),
        lost.body(body, rb)))),
    input.of(input.body(rb, mt, input.params(ps, In{[], []}))),
    String.to_upper(method), path, params.of(ps), mt}

def item.at(
  hit: Bool,
  +doc: Value.Json,
  +path: String,
  +method: String,
  +ips: List<&2, Value.Json>,
  +oper: Value.Json,
  rest: List<&2, Op>
) -> List<&2, Op>:
  match hit:
    case True{}:
      op(doc, path, method, ips, oper) <> rest
    case False{}:
      rest

# a Path Item's operations for the methods `ms`, in their order: one for
# each method whose member is an object (`op`), none for any other
def item(
  ms: List<&2, String>,
  +doc: Value.Json,
  +path: String,
  +it: Value.Json,
  +ips: List<&2, Value.Json>
) -> List<&2, Op>:
  match ms:
    case []:
      []
    case +method <> rest:
      +oper = Json.get(it, method)
      item.at(Json.is_obj(oper), doc, path, method, ips, oper,
        item(rest, doc, path, it, ips))

# the operations of the Path Items `ps`, in order, each one's in the order
# of `methods`, after its parameters with their references followed
def paths(ps: List<&2, Mem()>, +doc: Value.Json) -> List<&2, Op>:
  match ps:
    case []:
      []
    case (+path, +it) <> rest:
      List.append(&2, Op, item(methods(), doc, path, it, parameters(doc, it)),
        paths(rest, doc))

# an operation's tool name
def name(oper: Op) -> String:
  match oper:
    case Op{got, description, input, method, path, params, media}:
      got

# an operation under another tool name, all else as it was
def renamed(oper: Op, to: String) -> Op:
  match oper:
    case Op{name, description, input, method, path, params, media}:
      Op{to, description, input, method, path, params, media}

# operations' tool names, in order
def names(opers: List<&2, Op>) -> List<&2, String>:
  match opers:
    case []:
      []
    case one <> rest:
      name(one) <> names(rest)

# whether a name is one of `used`
def taken(used: List<&2, String>, +name: String) -> Bool:
  List.contains(~String, ~String.eq, used, name)

def fresh.at(hit: Bool, name: String, next: Unit -> String) -> String:
  match hit:
    case True{}:
      next(Unit{})
    case False{}:
      name

def fresh.go(
  tries: Nat,
  +n: Nat,
  +name: String,
  +used: List<&2, String>
) -> String:
  match tries:
    case 0n:
      name ++ "_" ++ String.concat(used)
    case 1n+left:
      +one = name ++ "_" ++ Nat.show(n)
      fresh.at(taken(used, one), one,
        _u => fresh.go(left, 1n+n, name, used))

# a name that is not in `used`: the first of `name_n`, `name_` and the next
# number, and so on that is not. A list of `k` names cannot hold the first
# `k` + 1 of those, so the name tried last, longer than the whole list, is
# there for the proof alone
def fresh(+n: Nat, +name: String, +used: List<&2, String>) -> String:
  fresh.go(1n+List.length(&2, String, used), n, name, used)

def times.at(hit: Bool, rest: Nat) -> Nat:
  match hit:
    case True{}:
      1n+rest
    case False{}:
      rest

# how many times a name is in a list
def times(xs: List<&2, String>, +name: String) -> Nat:
  match xs:
    case []:
      0n
    case one <> rest:
      times.at(String.eq(one, name), times(rest, name))

def unique.at(
  dup: Bool,
  +one: Op,
  rest: List<&2, Op>,
  used: List<&2, String>,
  seen: List<&2, String>
) -> Op:
  match dup:
    case False{}:
      one
    case True{}:
      renamed(one, fresh(1n+times(seen, name(one)), name(one),
        List.append(&2, String, used, names(rest))))

# operations each under a name of its own, after some whose names were
# `seen` and are now `used`: an operation whose name is not taken keeps it;
# the second of a name gets `name_2`, the third `name_3` and so on, or the
# next number whose name (`fresh`) no operation has, before it or after
def unique(
  opers: List<&2, Op>,
  +used: List<&2, String>,
  +seen: List<&2, String>
) -> List<&2, Op>:
  match opers:
    case []:
      []
    case +one <> +rest:
      +got = unique.at(taken(used, name(one)), one, rest, used, seen)
      got <> unique(rest, name(got) <> used, name(one) <> seen)

# every operation of a document, in the order of its paths (`paths`), each
# under a name of its own (`unique`): a tool is called by its name, so with
# two of one name a call would be the wrong request
def ops(+doc: Value.Json) -> List<&2, Op>:
  unique(paths(members(Json.get(doc, "paths")), doc), [], [])

# an operation's tool
def tool(oper: Op) -> Server.ToolSpec:
  match oper:
    case Op{name, description, input, method, path, params, media}:
      Server.ToolSpec{name, description, input}

# --- calls ---

def arg.at(has: Bool, +val: Value.Json) -> Maybe<&2, Value.Json>:
  match has:
    case True{}:
      Bool.pick(Maybe<&2, Value.Json>, is_null(val), None{}, Some{val})
    case False{}:
      None{}

# an argument's value when it is there and not null
def arg(+args: Value.Json, +name: String) -> Maybe<&2, Value.Json>:
  arg.at(Json.has(args, name), Json.get(args, name))

def plain.scalar(val: Value.Json) -> String:
  match val:
    case Value.JStr{str}:
      str
    case Value.JSpan{src, +n}:
      Value.span.str(src, n, U32.is_zero(n))
    case Value.JNum{raw}:
      raw
    case Value.JBool{True{}}:
      "true"
    case Value.JBool{False{}}:
      "false"
    case other:
      Json.print(other)

def plain.item(val: Value.Json) -> String:
  match val:
    case Value.JNull{}:
      ""
    case other:
      plain.scalar(other)

def plain.items(items: List<&2, Value.Json>) -> List<&2, String>:
  match items:
    case []:
      []
    case one <> rest:
      plain.item(one) <> plain.items(rest)

# a value as the text of a parameter: a string as itself, a number as its
# text, a boolean as `true` or `false`, an array as its items' texts joined
# by `,` (style simple), anything else as its JSON
def plain(val: Value.Json) -> String:
  match val:
    case Value.JArr{+cs}:
      String.join(plain.items(Json.items(Value.JArr{cs})), ",")
    case other:
      plain.scalar(other)

def swap.at(
  hit: Bool,
  +text: String,
  +pat: String,
  rep: String,
  more: Unit -> String
) -> String:
  match hit:
    case True{}:
      rep ++ String.drop(text, String.length(pat))
    case False{}:
      more(Unit{})

# a string with its first `pat` replaced by `rep`
def swap(text: String, +pat: String, +rep: String) -> String:
  match text:
    case SNil{}:
      SNil{}
    case SCon{+ch, +rest}:
      swap.at(String.starts_with(SCon{ch, rest}, pat), SCon{ch, rest}, pat, rep,
        _u => SCon{ch, swap(rest, pat, rep)})

# whether a text is no path segment: an empty one makes `/pets/{id}` the
# path `/pets/`, and `.` and `..` are dot segments, which URL resolution
# removes, `..` with the segment before it (RFC 3986 5.2.4), escaped or not
# (WHATWG URL)
def no_segment(+text: String) -> Bool:
  Bool.or(String.is_empty(text),
    Bool.or(String.eq(text, "."), String.eq(text, "..")))

def fill.at(none: Bool, path: String, name: String, text: String) -> String:
  match none:
    case True{}:
      path
    case False{}:
      swap(path, "{" ++ name ++ "}", Pct.quote(False{}, text))

def fill.text(path: String, +name: String, +text: String) -> String:
  fill.at(no_segment(text), path, name, text)

# a path template with its first `{name}` replaced by the value's text,
# percent-encoded as a path segment; the template itself when the text is no
# segment (`no_segment`), so a call never reaches another path than its
# operation's
def fill(path: String, +name: String, val: Value.Json) -> String:
  fill.text(path, name, plain(val))

def query.item(+name: String, val: Value.Json) -> List<&2, Qs.Kv()>:
  match val:
    case Value.JNull{}:
      []
    case other:
      [(name, plain.scalar(other))]

def query.items(+name: String, items: List<&2, Value.Json>) -> List<&2, Qs.Kv()>:
  match items:
    case []:
      []
    case one <> rest:
      List.append(&2, Qs.Kv(), query.item(name, one), query.items(name, rest))

# a query parameter's pairs: one for each item of an array that is not
# null, else one of the value's text (style form, explode true)
def query(+name: String, val: Value.Json) -> List<&2, Qs.Kv()>:
  match val:
    case Value.JArr{+cs}:
      query.items(name, Json.items(Value.JArr{cs}))
    case other:
      [(name, plain(other))]

# a request being built: the path, the query's pairs and the header fields
type Req is Data:
  Req{path: String, query: List<&2, Qs.Kv()>, headers: List<&2, Http.Header>}

# a parameter's value put in a request: a path parameter filled into the
# path (`fill`), a query parameter's pairs added to the query (`query`), a
# header parameter a header field of its name in lower case and its text
# (`plain`); a cookie parameter, or one of no known location, changes
# nothing
def req.put.at(
  place: Place,
  +name: String,
  val: Value.Json,
  path: String,
  pairs: List<&2, Qs.Kv()>,
  hs: List<&2, Http.Header>
) -> Req:
  match place:
    case InPath{}:
      Req{fill(path, name, val), pairs, hs}
    case InQuery{}:
      Req{path, List.append(&2, Qs.Kv(), pairs, query(name, val)), hs}
    case InHeader{}:
      Req{path, pairs, List.append(&2, Http.Header, hs,
        [Http.H{String.to_lower(name), plain(val)}])}
    case InCookie{}:
      Req{path, pairs, hs}
    case InNone{}:
      Req{path, pairs, hs}

def req.put(place: Place, +name: String, val: Value.Json, sofar: Req) -> Req:
  match sofar:
    case Req{path, pairs, hs}:
      req.put.at(place, name, val, path, pairs, hs)

def req.arg(
  got: Maybe<&2, Value.Json>,
  place: Place,
  +name: String,
  sofar: Req
) -> Req:
  match got:
    case None{}:
      sofar
    case Some{val}:
      req.put(place, name, val, sofar)

# a request with each parameter that has an argument there and not null
# put in it (`req.put`), in order
def req.params(ps: List<&2, Param>, +args: Value.Json, sofar: Req) -> Req:
  match ps:
    case []:
      sofar
    case Param{+name, place} <> rest:
      req.params(rest, args, req.arg(arg(args, name), place, name, sofar))

def body.text.of(json: Bool, val: Value.Json) -> String:
  match json:
    case True{}:
      Json.print(val)
    case False{}:
      plain.scalar(val)

def body.of(+mt: String, got: Maybe<&2, Value.Json>) -> Maybe<&2, String>:
  match got:
    case None{}:
      None{}
    case Some{val}:
      Some{body.text.of(String.eq(mt, "application/json"), val)}

# a request's body: the `requestBody` argument, when the operation has a
# body and the argument is there and not null, as JSON for
# application/json, else a string as itself and anything else as its JSON
def body.arg(none: Bool, +mt: String, +args: Value.Json) -> Maybe<&2, String>:
  match none:
    case True{}:
      None{}
    case False{}:
      body.of(mt, arg(args, "requestBody"))

# the header field naming a body's media type, when there is a body
def ctype(+mt: String, body: Maybe<&2, String>) -> List<&2, Http.Header>:
  match body:
    case None{}:
      []
    case Some{_b}:
      [Http.H{"Content-Type", mt}]

# a query string: none for no pairs, else `?` and the pairs form-encoded
def query.text(pairs: List<&2, Qs.Kv()>) -> String:
  match pairs:
    case []:
      ""
    case one <> rest:
      "?" ++ Qs.urlencode(one <> rest)

# the request built, or the path when a template expression is still in it
def call.send(
  unfilled: Bool,
  method: String,
  +mt: String,
  +body: Maybe<&2, String>,
  path: String,
  pairs: List<&2, Qs.Kv()>,
  hs: List<&2, Http.Header>
) -> Call:
  match unfilled:
    case True{}:
      Unfilled{path}
    case False{}:
      Send{method, path ++ query.text(pairs), List.append(&2, Http.Header,
        Http.H{"Accept", "application/json"} <> hs, ctype(mt, body)), body}

def call.of(
  method: String,
  +mt: String,
  +body: Maybe<&2, String>,
  built: Req
) -> Call:
  match built:
    case Req{+path, pairs, hs}:
      call.send(String.contains(path, "{"), method, mt, body, path, pairs, hs)

# the request a call of an operation stands for, with these arguments:
# each parameter with an argument there and not null put in the request
# (`req.params`), the header fields Accept: application/json, then the
# header parameters', then Content-Type when there is a body (`body.arg`);
# or Unfilled when the path still holds a `{`
def call(oper: Op, +args: Value.Json) -> Call:
  match oper:
    case Op{name, description, input, method, path, params, +mt}:
      call.of(method, mt, body.arg(String.is_empty(mt), mt, args),
        req.params(params, args, Req{path, [], []}))

# --- checking a call's arguments ---

# whether every character is a digit
def digits(text: String) -> Bool:
  match text:
    case SNil{}:
      True{}
    case SCon{ch, rest}:
      and.then(Char.is_digit(ch), _u => digits(rest))

# whether a number's text is an integer: an optional `-`, then digits
def int.text(text: String) -> Bool:
  match text:
    case SNil{}:
      False{}
    case SCon{'-', +rest}:
      Bool.and(Bool.not(String.is_empty(rest)), digits(rest))
    case SCon{ch, rest}:
      digits(SCon{ch, rest})

def kind.int(val: Value.Json) -> Bool:
  match val:
    case Value.JNum{raw}:
      int.text(raw)
    case other:
      False{}

def kind.str(val: Value.Json) -> Bool:
  match val:
    case Value.JStr{_s}:
      True{}
    case Value.JSpan{_src, _n}:
      True{}
    case other:
      False{}

def kind.num(val: Value.Json) -> Bool:
  match val:
    case Value.JNum{_raw}:
      True{}
    case other:
      False{}

def kind.bool(val: Value.Json) -> Bool:
  match val:
    case Value.JBool{_b}:
      True{}
    case other:
      False{}

# the JSON type of a value, as JSON Schema names it
def kind.name(val: Value.Json) -> String:
  match val:
    case Value.JNull{}:
      "null"
    case Value.JBool{_b}:
      "boolean"
    case Value.JNum{_r}:
      "number"
    case Value.JStr{_s}:
      "string"
    case Value.JSpan{_src, _n}:
      "string"
    case Value.JArr{_c}:
      "array"
    case Value.JObj{_c}:
      "object"
    case other:
      "unknown"

# whether a value is of the JSON Schema type named `typ`: string, number,
# integer (a number whose text is an integer), boolean, array, object or
# null; true for a name JSON Schema does not have
def kind(+typ: String, +val: Value.Json) -> Bool:
  +int = kind.int(val)
  Bool.pick(Bool, String.eq(typ, "integer"), int,
    Bool.pick(Bool, String.eq(typ, "string"), kind.str(val),
      Bool.pick(Bool, String.eq(typ, "number"), kind.num(val),
        Bool.pick(Bool, String.eq(typ, "boolean"), kind.bool(val),
          Bool.pick(Bool, String.eq(typ, "array"), Json.is_arr(val),
            Bool.pick(Bool, String.eq(typ, "object"), Json.is_obj(val),
              Bool.pick(Bool, String.eq(typ, "null"), is_null(val), True{})))))))

# whether a value is of one of the types an array of names lists
def kinds(types: List<&2, Value.Json>, +val: Value.Json) -> Bool:
  match types:
    case []:
      False{}
    case one <> rest:
      or.else(kind(Maybe.default(&2, String, Json.as_str(one), ""), val),
        _u => kinds(rest, val))

# whether a value is of a schema's `type`: the type it names, or one of the
# types an array of names lists; true for a schema with no `type`
def typed(typ: Value.Json, +val: Value.Json) -> Bool:
  match typ:
    case Value.JStr{str}:
      kind(str, val)
    case Value.JSpan{src, +n}:
      kind(Value.span.str(src, n, U32.is_zero(n)), val)
    case Value.JArr{+cs}:
      kinds(Json.items(Value.JArr{cs}), val)
    case other:
      True{}

# whether a value is of one of the `anyOf` alternatives' types
def alts(choices: List<&2, Value.Json>, +val: Value.Json) -> Bool:
  match choices:
    case []:
      False{}
    case one <> rest:
      or.else(typed(Json.get(one, "type"), val), _u => alts(rest, val))

def same.json(+val: Value.Json, items: List<&2, Value.Json>) -> Bool:
  match items:
    case []:
      False{}
    case one <> rest:
      or.else(String.eq(Json.print(one), Json.print(val)),
        _u => same.json(val, rest))

# whether a value fits a property's schema, one level deep: its `type`
# (`typed`), one of its `anyOf` alternatives' types when it has `anyOf`,
# and one of its `enum` values when it has `enum`
def fits(+sch: Value.Json, +val: Value.Json) -> Bool:
  +any = Json.get(sch, "anyOf")
  +en = Json.get(sch, "enum")
  Bool.and(typed(Json.get(sch, "type"), val),
    Bool.and(Bool.or(Bool.not(Json.is_arr(any)), alts(Json.items(any), val)),
      Bool.or(Bool.not(Json.is_arr(en)), same.json(val, Json.items(en)))))

def missing.at(
  has: Bool,
  name: String,
  more: Unit -> Maybe<&2, String>
) -> Maybe<&2, String>:
  match has:
    case True{}:
      more(Unit{})
    case False{}:
      Some{name ++ ": Required"}

# what the first required name the arguments do not have is missing
def missing(req: List<&2, Value.Json>, +args: Value.Json) -> Maybe<&2, String>:
  match req:
    case []:
      None{}
    case one <> rest:
      +name = Maybe.default(&2, String, Json.as_str(one), "")
      missing.at(Json.has(args, name), name, _u => missing(rest, args))

def wanted.of(typ: Maybe<&2, String>, val: Value.Json) -> String:
  match typ:
    case Some{str}:
      "Expected " ++ str ++ ", received " ++ kind.name(val)
    case None{}:
      "Invalid input"

# what is wrong with a value that does not fit its schema: the type it
# should have had, when the schema names one, and the type it has
def wanted(sch: Value.Json, val: Value.Json) -> String:
  wanted.of(Json.as_str(Json.get(sch, "type")), val)

def bad.at(
  ok: Bool,
  name: String,
  sch: Value.Json,
  val: Value.Json,
  more: Unit -> Maybe<&2, String>
) -> Maybe<&2, String>:
  match ok:
    case True{}:
      more(Unit{})
    case False{}:
      Some{name ++ ": " ++ wanted(sch, val)}

# what is wrong with the first property whose argument is there and does
# not fit its schema (`fits`)
def bad(ps: List<&2, Mem()>, +args: Value.Json) -> Maybe<&2, String>:
  match ps:
    case []:
      None{}
    case (+name, +sch) <> rest:
      bad.at(Bool.or(Bool.not(Json.has(args, name)), fits(sch, Json.get(args,
        name))), name, sch, Json.get(args, name), _u => bad(rest, args))

def check.of(name: String, why: Maybe<&2, String>) -> Maybe<&2, String>:
  match why:
    case None{}:
      None{}
    case Some{got}:
      Some{"Invalid arguments for tool '" ++ name ++ "': " ++ got}

# what is wrong with a call's arguments, when anything is: a required name
# they do not have (`missing`), else a property they have whose value does
# not fit its schema (`bad`); none when neither
def check(oper: Op, +args: Value.Json) -> Maybe<&2, String>:
  match oper:
    case Op{name, description, +input, method, path, params, media}:
      check.of(name, first(missing(Json.items(Json.get(input, "required")),
        args), bad(members(Json.get(input, "properties")), args)))

# --- a server of a document ---

# each operation's tool, in order
def tools(opers: List<&2, Op>) -> List<&2, Server.ToolSpec>:
  match opers:
    case []:
      []
    case one <> rest:
      tool(one) <> tools(rest)

# the server of a document: named by its title and version, with a tool for
# each of its operations
def server(+doc: Value.Json, instructions: String) -> Server.Server:
  +info = Json.get(doc, "info")
  Server.Server{str.at(info, "title"), str.at(info, "version"), instructions,
    tools(ops(doc))}

# --- running a call ---

# what a tool call comes to: an answer with nothing sent, or a request to send
type Plan is Data:
  Refused{out: Rpc.Out}
  Ask{method: String, target: String, headers: List<&2, Http.Header>,
    body: String}

def find.at(hit: Bool, one: Op, later: Maybe<&2, Op>) -> Maybe<&2, Op>:
  match hit:
    case True{}:
      Some{one}
    case False{}:
      later

# the first operation whose tool has this name
def find(opers: List<&2, Op>, +wanted: String) -> Maybe<&2, Op>:
  match opers:
    case []:
      None{}
    case +one <> rest:
      find.at(String.eq(name(one), wanted), one, find(rest, wanted))

# a call refused for its parameters
def plan.refused(why: String) -> Plan:
  Refused{Rpc.Err{Rpc.InvalidParams{}, why}}

# the request built, unless its path could not be filled
def plan.send(got: Call) -> Plan:
  match got:
    case Send{method, target, headers, body}:
      Ask{method, target, headers, Maybe.default(&2, String, body, "")}
    case Unfilled{path}:
      plan.refused("No value for a parameter of " ++ path)

def plan.checked(oper: Op, args: Value.Json, wrong: Maybe<&2, String>) -> Plan:
  match wrong:
    case Some{why}:
      plan.refused(why)
    case None{}:
      plan.send(call(oper, args))

def plan.found(wanted: String, +args: Value.Json, got: Maybe<&2, Op>) -> Plan:
  match got:
    case None{}:
      plan.refused("Unknown tool: " ++ wanted)
    case Some{+oper}:
      plan.checked(oper, args, check(oper, args))

# what a call of the tool `wanted` with these arguments comes to
def plan(opers: List<&2, Op>, +wanted: String, args: Value.Json) -> Plan:
  plan.found(wanted, args, find(opers, wanted))

# whether a status is one of success, 200 to 299
def success(+status: U32) -> Bool:
  Bool.and(U32.is_le(200, status), U32.is_lt(status, 300))

# the tool result of a successful body that is JSON
def outcome.json(body: String, is_obj: Bool, val: Value.Json) -> Value.Json:
  match is_obj:
    case True{}:
      Server.structured(val, False{})
    case False{}:
      Server.result([Server.text(body)], False{})

# the tool result of a successful body
def outcome.read(body: String, got: Maybe<&2, Value.Json>) -> Value.Json:
  match got:
    case None{}:
      Server.result([Server.text(body)], False{})
    case Some{+val}:
      outcome.json(body, Json.is_obj(val), val)

def outcome.body(ok: Bool, +body: String) -> Value.Json:
  match ok:
    case True{}:
      outcome.read(body, Json.parse(body))
    case False{}:
      Server.result([Server.text(body)], True{})

# what the API's reply makes of the call
def outcome(reply: Http.Reply) -> Rpc.Out:
  match reply:
    case Http.Torn{why}:
      Rpc.Err{Rpc.InternalError{}, why}
    case Http.Reply{status, _headers, body}:
      Rpc.Ok{outcome.body(success(status), body)}

# does what is planned: the refusal, or the request sent with `send` and its
# reply made the call's answer
def run.on(
  got: Plan,
  send: String -> String -> List<&2, Http.Header> -> String -> IO(Http.Reply)
) -> IO(Rpc.Out):
  match got:
    case Refused{out}:
      IO.pure(Rpc.Out, out)
    case Ask{method, target, headers, body}:
      IO.bind(Http.Reply, Rpc.Out, send(method, target, headers, body),
        reply => IO.pure(Rpc.Out, outcome(reply)))

# one call of a tool made of these operations, its request sent with `send`
# (method, target, header fields, body; "" for no body)
def run(
  opers: List<&2, Op>,
  wanted: String,
  args: Value.Json,
  send: String -> String -> List<&2, Http.Header> -> String -> IO(Http.Reply)
) -> IO(Rpc.Out):
  run.on(plan(opers, wanted, args), send)
