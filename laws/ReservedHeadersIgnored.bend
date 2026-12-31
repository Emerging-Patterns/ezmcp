# `oas/v3.1.0#parameter-object`, name: "If `in` is "header" and the `name`
# field is "Accept", "Content-Type" or "Authorization", the parameter
# definition SHALL be ignored." Header names are case-insensitive (RFC 9110
# §5.1), so in any letters' case. An operation with such a parameter, its own
# or its Path Item's, has no input property of it and sends no header field
# for it: `Accept` and `Content-Type` are ezmcp's (laws/CallsBuildRequests.bend),
# and credentials the caller's. Every other parameter is kept, in order, one
# of those names in the query among them
import Base
import ezjson@1.15.0.0/main.bend as Json
import ezjson@1.15.0.0/src/value.bend as Value
import ../src/openapi.bend as Openapi

# whether no parameter is a header field of a reserved name
def clear(ps: List<&2, Openapi.Param>) -> Bool:
  match ps:
    case []:
      True{}
    case Openapi.Param{name, Openapi.InHeader{}} <> rest:
      Bool.and(Bool.not(Openapi.reserved(name)), clear(rest))
    case _other <> rest:
      clear(rest)

# an operation's input schema and parameters
def input(oper: Openapi.Op) -> Value.Json & List<&2, Openapi.Param>:
  match oper:
    case Openapi.Op{_name, _description, got, _method, _path, params, _media}:
      (got, params)

# LAW: no request has a header field of a reserved name from a parameter
law oas_reserved_clear:
  for ps: List<&2, Value.Json>
  {clear(Openapi.params.of(Openapi.usable(ps))) == True{} : Bool}

# LAW: the reserved names are these three, in letters of any case
law oas_reserved:
  for +name: String
  {Openapi.reserved(name) == List.contains(~String, ~String.eq, ["accept",
    "content-type", "authorization"], String.to_lower(name)) : Bool}

# LAW: a parameter to ignore is left out
law oas_usable_skip:
  for +one: Value.Json
  for rest: List<&2, Value.Json>
  for e: {Openapi.ignored(one) == True{} : Bool}
  {Openapi.usable(one <> rest) == Openapi.usable(rest) : List<&2, Value.Json>}

# LAW: any other is kept, in order
law oas_usable_keep:
  for +one: Value.Json
  for rest: List<&2, Value.Json>
  for e: {Openapi.ignored(one) == False{} : Bool}
  {Openapi.usable(one <> rest) == one <> Openapi.usable(rest)
    : List<&2, Value.Json>}

# LAW: only a header parameter is ignored
law oas_ignored_header:
  for +one: Value.Json
  for e: {String.eq(Openapi.str.at(one, "in"), "header") == False{} : Bool}
  {Openapi.ignored(one) == False{} : Bool}

# LAW: and an operation's input and parameters are of those kept
law oas_op_usable:
  for +doc: Value.Json
  for +path: String
  for +method: String
  for +ips: List<&2, Value.Json>
  for +oper: Value.Json
  for +ps: List<&2, Value.Json>
  for +rb: Value.Json
  for +mt: String
  for ep: {Openapi.usable(Openapi.params.merge(Openapi.parameters(doc, oper),
    ips)) == ps : List<&2, Value.Json>}
  for eb: {Openapi.dereferenced(doc, Json.get(oper, "requestBody")) == rb
    : Value.Json}
  for em: {Openapi.media.of(rb, Json.is_obj(rb)) == mt : String}
  {input(Openapi.op(doc, path, method, ips, oper))
    == (Openapi.input.of(Openapi.input.body(rb, mt, Openapi.input.params(ps,
      Openapi.In{[], []}))), Openapi.params.of(ps))
    : Value.Json & List<&2, Openapi.Param>}
