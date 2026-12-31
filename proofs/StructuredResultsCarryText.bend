# proofs of laws/StructuredResultsCarryText.bend
import Base
import ezjson@1.15.0.0/main.bend as Json
import ezjson@1.15.0.0/src/value.bend as Value
import ../src/server.bend as Server
import ../laws/StructuredResultsCarryText.bend as Laws
import ./lemmas/ArrayItemsRoundTrip.bend as M1

def Laws.structured_value(v, bad, e):
  f = Equal.sym(Bool, Json.is_obj(v), True{}, e)
  %f : {Json.get(Server.structured.of(v, bad, _), "structuredContent") == v
    : Value.Json}
  {==}

# a result has structured content exactly when it was built for an object
def structured.has(
  +v: Value.Json,
  bad: Bool,
  is_obj: Bool
) -> {Json.has(Server.structured.of(v, bad, is_obj), "structuredContent") == is_obj : Bool}:
  match is_obj:
    case True{}:
      {==}
    case False{}:
      {==}

def Laws.structured_object(v, bad):
  structured.has(v, bad, Json.is_obj(v))

def Laws.structured_other(v, bad, e):
  f = Equal.sym(Bool, Json.is_obj(v), False{}, e)
  %f : {Server.structured.of(v, bad, _)
    == Server.result([Server.text(Json.print(v))], bad) : Value.Json}
  {==}

# the content is the text block, with structured content or without
def structured.content(
  +v: Value.Json,
  bad: Bool,
  is_obj: Bool
) -> {Json.items(Json.get(Server.structured.of(v, bad, is_obj), "content"))
  == [Server.text(Json.print(v))] : List<&2, Value.Json>}:
  match is_obj:
    case True{}:
      M1.eq.items_arr([Server.text(Json.print(v))])
    case False{}:
      M1.eq.items_arr([Server.text(Json.print(v))])

def Laws.structured_text(v, bad):
  structured.content(v, bad, Json.is_obj(v))
