# `server/tools#tool`: `inputSchema` is "JSON Schema defining expected
# parameters"; schema.json's `Tool` has as its `inputSchema`'s `properties`
# an object each of whose members is an object, so a client that checks a
# `tools/list` result against it (the official TypeScript SDK's does) refuses
# the whole list, every tool in it, for one property that is `null` or
# `true`. Every property of an operation's input schema is an object. A
# mapped schema (laws/SchemasMappedToJsonSchema.bend) that is one is the
# property's as it is; any other is `{}`, which allows any value. That is
# what the schema `true` means, and a Media Type Object with no `schema`
# (`oas/v3.1.0#media-type-object`) says nothing of its value: an
# `application/json` body without one is any JSON, sent as JSON
# (openapi-mcp-generator types it as a string)
import Base
import ezjson@1.14.0.0/main.bend as Json
import ezjson@1.14.0.0/src/value.bend as Value
import ../src/openapi.bend as Openapi

# whether every member's value is an object
def objects(props: List<&2, Openapi.Mem()>) -> Bool:
  match props:
    case []:
      True{}
    case (_key, val) <> rest:
      Bool.and(Json.is_obj(val), objects(rest))

# the properties of an input
def properties(st: Openapi.In) -> List<&2, Openapi.Mem()>:
  match st:
    case Openapi.In{props, _req}:
      props

# LAW: every property an operation's parameters and body make is an object
law oas_properties:
  for +ps: List<&2, Value.Json>
  for +rb: Value.Json
  for +mt: String
  {objects(properties(Openapi.input.body(rb, mt, Openapi.input.params(ps,
    Openapi.In{[], []})))) == True{} : Bool}

# LAW: a schema that is an object is the property's
law oas_property_object:
  for +val: Value.Json
  for e: {Json.is_obj(val) == True{} : Bool}
  {Openapi.property(val) == val : Value.Json}

# LAW: any other is the empty schema
law oas_property_any:
  for +val: Value.Json
  for e: {Json.is_obj(val) == False{} : Bool}
  {Openapi.property(val) == Openapi.object([]) : Value.Json}
