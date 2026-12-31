# `2025-11-25/basic/lifecycle`: `serverInfo` names the server and its
# version; an OpenAPI Info Object has the API's `title` and `version`.
# `openapi.server(doc, instructions)` is the server of those two ("" for one
# the document does not give as a string), with the instructions it was
# given, and one tool for each of the document's operations
# (laws/OperationsFromPaths.bend), in their order
import Base
import ezjson@1.15.0.0/main.bend as Json
import ezjson@1.15.0.0/src/value.bend as Value
import ../src/openapi.bend as Openapi
import ../src/server.bend as Server

# LAW: the document's title and version, and a tool for each operation
law document_server:
  for +doc: Value.Json
  for instructions: String
  {Openapi.server(doc, instructions) == Server.Server{
    Openapi.str.at(Json.get(doc, "info"), "title"),
    Openapi.str.at(Json.get(doc, "info"), "version"), instructions,
    Openapi.tools(Openapi.ops(doc))} : Server.Server}

# LAW: there is one tool for each operation
law tools_count:
  for ops: List<&2, Openapi.Op>
  {List.length(&2, Server.ToolSpec, Openapi.tools(ops))
    == List.length(&2, Openapi.Op, ops) : Nat}

# LAW: and each operation is its tool, in order
law tools_each:
  for +op: Openapi.Op
  for rest: List<&2, Openapi.Op>
  {Openapi.tools(op <> rest) == Openapi.tool(op) <> Openapi.tools(rest)
    : List<&2, Server.ToolSpec>}
