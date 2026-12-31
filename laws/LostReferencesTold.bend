# `oas/v3.1.0#operation-object`: an operation's parameters "can use the
# Reference Object to link to parameters", and its body may be one too. A
# reference may lead nowhere: to nothing in the document, to another document
# (which ezmcp does not read), to itself, or to something that is no
# parameter. No argument can be made of it, and a tool that left it out in
# silence would be called without it. So a tool whose operation has such
# references has at the end of its description, after a blank line, `Missing
# from the input: the OpenAPI document has no parameter or body at ` and the
# references as the document writes them, joined by `, `: its Path Item's
# parameters', then its own, then its body's. A parameter's reference is one
# when what it leads to has no name (a non-empty string `name`), a body's when
# it has no `content`. An operation with none has its own description
# (laws/DescriptionsFromOperations.bend). (openapi-mcp-generator makes no
# tool at all of a document with a reference that does not resolve)
import Base
import ezjson@1.14.0.0/main.bend as Json
import ezjson@1.14.0.0/src/value.bend as Value
import ../src/openapi.bend as Openapi

# an operation's description
def description(oper: Openapi.Op) -> String:
  match oper:
    case Openapi.Op{_name, got, _input, _method, _path, _params, _media}:
      got

# LAW: an operation's description ends with its lost references
law oas_lost_told:
  for +doc: Value.Json
  for +path: String
  for +method: String
  for +ips: List<&2, Value.Json>
  for +oper: Value.Json
  {description(Openapi.op(doc, path, method, ips, oper))
    == Openapi.noted(Openapi.describe(Json.as_str(Json.get(oper, "description")),
      Json.as_str(Json.get(oper, "summary")), method, path),
      List.append(&2, String, Openapi.lost(ips), List.append(&2, String,
      Openapi.lost(Openapi.parameters(doc, oper)), Openapi.lost.body(Json.get(
      oper, "requestBody"), Openapi.dereferenced(doc, Json.get(oper,
      "requestBody")))))) : String}

# LAW: with none lost it is the operation's own
law oas_noted_none:
  for text: String
  {Openapi.noted(text, []) == text : String}

# LAW: with some it says which
law oas_noted_some:
  for text: String
  for one: String
  for rest: List<&2, String>
  {Openapi.noted(text, one <> rest) == text
    ++ ("\n\nMissing from the input: the OpenAPI document has no "
    ++ ("parameter or body at " ++ String.join(one <> rest, ", "))) : String}

# LAW: a holder's parameters are its `parameters`, each with its reference
# followed
law oas_parameters:
  for +doc: Value.Json
  for +holder: Value.Json
  {Openapi.parameters(doc, holder) == Openapi.kept(Json.items(Json.get(holder,
    "parameters")), Json.items(Openapi.dereferenced(doc, Json.get(holder,
    "parameters")))) : List<&2, Value.Json>}

# LAW: a parameter with its reference followed is what that leads to when
# that has a name
law oas_kept_found:
  for raw: Value.Json
  for +got: Value.Json
  for raws: List<&2, Value.Json>
  for gots: List<&2, Value.Json>
  for e: {Openapi.has_name(got) == True{} : Bool}
  {Openapi.kept(raw <> raws, got <> gots) == got <> Openapi.kept(raws, gots)
    : List<&2, Value.Json>}

# LAW: else it is the reference
law oas_kept_lost:
  for raw: Value.Json
  for +got: Value.Json
  for raws: List<&2, Value.Json>
  for gots: List<&2, Value.Json>
  for e: {Openapi.has_name(got) == False{} : Bool}
  {Openapi.kept(raw <> raws, got <> gots) == raw <> Openapi.kept(raws, gots)
    : List<&2, Value.Json>}

# LAW: which is lost, having no name
law oas_lost_ref:
  for +one: Value.Json
  for rest: List<&2, Value.Json>
  for +ref: String
  for en: {Openapi.has_name(one) == False{} : Bool}
  for er: {Json.as_str(Json.get(one, "$ref")) == Some{ref}
    : Maybe<&2, String>}
  {Openapi.lost(one <> rest) == ref <> Openapi.lost(rest) : List<&2, String>}

# LAW: a parameter with a name is not
law oas_lost_named:
  for +one: Value.Json
  for rest: List<&2, Value.Json>
  for e: {Openapi.has_name(one) == True{} : Bool}
  {Openapi.lost(one <> rest) == Openapi.lost(rest) : List<&2, String>}

# LAW: a body's reference is lost when what it leads to has no content
law oas_lost_body:
  for +raw: Value.Json
  for +rb: Value.Json
  for +ref: String
  for ec: {Json.is_obj(Json.get(rb, "content")) == False{} : Bool}
  for er: {Json.as_str(Json.get(raw, "$ref")) == Some{ref}
    : Maybe<&2, String>}
  {Openapi.lost.body(raw, rb) == [ref] : List<&2, String>}

# LAW: and not when it has
law oas_lost_body_found:
  for +raw: Value.Json
  for +rb: Value.Json
  for e: {Json.is_obj(Json.get(rb, "content")) == True{} : Bool}
  {Openapi.lost.body(raw, rb) == [] : List<&2, String>}
