# `server/tools#structured-content`: "Structured content is returned as a JSON
# object in the `structuredContent` field of a result" (schema.json's
# `CallToolResult` allows nothing but an object there, and the official SDKs'
# clients refuse a whole result that has anything else), and "a tool that
# returns structured content **SHOULD** also return the serialized JSON in a
# TextContent block." `result.json(v)` has `structuredContent` exactly `v`
# when `v` is an object, and no `structuredContent` when it is anything else
# (an array, a string, a number, a boolean, null). Its `content` is exactly
# one text block holding `v`'s JSON text, whatever `v` is
import Base
import ezjson@1.14.0.0/main.bend as Json
import ezjson@1.14.0.0/src/value.bend as Value
import ../src/server.bend as Server

# LAW: an object's structured content is the object itself
law structured_value:
  for +v: Value.Json
  for bad: Bool
  for e: {Json.is_obj(v) == True{} : Bool}
  {Json.get(Server.structured(v, bad), "structuredContent") == v : Value.Json}

# LAW: a result has structured content exactly when the value is an object
law structured_object:
  for +v: Value.Json
  for bad: Bool
  {Json.has(Server.structured(v, bad), "structuredContent") == Json.is_obj(v)
    : Bool}

# LAW: any other value is a plain result of its text
law structured_other:
  for +v: Value.Json
  for bad: Bool
  for e: {Json.is_obj(v) == False{} : Bool}
  {Server.structured(v, bad) == Server.result([Server.text(Json.print(v))], bad)
    : Value.Json}

# LAW: the content is one text block of the value's JSON text
law structured_text:
  for +v: Value.Json
  for bad: Bool
  {Json.items(Json.get(Server.structured(v, bad), "content"))
    == [Server.text(Json.print(v))] : List<&2, Value.Json>}
