# examples/openapi: an OpenAPI document as an MCP server. The document is
# read at run time (here, parsed from the text below), so the server rides
# in the context and is served with `http.serve_from`. A tool call is
# checked against its input schema, refused with -32602 when it does not
# fit, and else its request is sent and the API's reply is the answer. Here
# `send` answers each request with the request itself; a real server sends it
# to the API with ezhttp.
#
#   openapi list                 the tools/list result
#   openapi call NAME ARGS       the request a call stands for
#   openapi http PORT N          POST /mcp on 127.0.0.1:PORT, for N
#                                connections
import Base
import ezjson@1.15.0.0/main.bend as Json
import ezjson@1.15.0.0/src/value.bend as Value
import ezhttp@0.61.0.0/src/http.bend as Http
import ../../main.bend as Mcp
import ../../src/server.bend as Server
import ../../src/rpc.bend as Rpc
import ../../src/openapi.bend as Openapi

# a small API: a path parameter, a query array, a header, a JSON body by
# reference, an operation with no operationId
def doc.text() -> String:
  "{\"openapi\":\"3.1.0\",\"info\":{\"title\":\"pets\",\"version\":\"1.0.0\"},\"paths\":{\"/pets/{pet_id}\":{\"parameters\":[{\"name\":\"pet_id\",\"in\":\"path\",\"required\":true,\"schema\":{\"type\":\"integer\"}}],\"get\":{\"operationId\":\"get_pet\",\"summary\":\"One pet\",\"parameters\":[{\"name\":\"fields\",\"in\":\"query\",\"schema\":{\"type\":\"array\",\"items\":{\"type\":\"string\"}}},{\"name\":\"X-Trace\",\"in\":\"header\",\"schema\":{\"type\":\"string\"}}]},\"put\":{\"operationId\":\"pets.update\",\"description\":\"Update a pet\",\"requestBody\":{\"required\":true,\"content\":{\"application/json\":{\"schema\":{\"$ref\":\"#/components/schemas/Pet\"}}}}}},\"/pets\":{\"post\":{\"requestBody\":{\"content\":{\"text/plain\":{}}}}}},\"components\":{\"schemas\":{\"Pet\":{\"type\":\"object\",\"properties\":{\"name\":{\"type\":\"string\",\"nullable\":true},\"age\":{\"type\":\"integer\",\"example\":3}},\"required\":[\"name\"]}}}}"

# the operations and their server, as the runner is given them
type Api is Data:
  Api{srv: Server.Server, ops: List<&2, Openapi.Op>}

def api.of(+doc: Value.Json) -> Api:
  Api{Mcp.openapi.server(doc, ""), Mcp.openapi.ops(doc)}

# the server and operations of the document above
def api() -> Api:
  api.of(Maybe.default(&2, Value.Json, Json.parse(doc.text()), Json.null()))

def api.srv(got: Api) -> Server.Server:
  match got:
    case Api{srv, _ops}:
      srv

# the fields as a request head writes them, one to a line
def headers(hs: List<&2, Http.Header>) -> String:
  match hs:
    case []:
      ""
    case Http.H{name, value} <> rest:
      "\n" ++ name ++ ": " ++ value ++ headers(rest)

# the body after a blank line, if there is one
def after(body: String, none: Bool) -> String:
  match none:
    case True{}:
      ""
    case False{}:
      "\n\n" ++ body

# stands for the API: a 200 reply whose body is the request as HTTP/1.1
# writes its head, then the body
def send(
  method: String,
  target: String,
  hs: List<&2, Http.Header>,
  body: String
) -> IO(Http.Reply):
  +text = body
  IO.pure(Http.Reply, Http.Reply{200, [], method ++ " " ++ target ++ headers(hs)
    ++ after(text, String.is_empty(text))})

# a tool call
def run(got: Api, name: String, args: Value.Json) -> IO(Rpc.Out):
  match got:
    case Api{_srv, ops}:
      Mcp.openapi.run(ops, name, args, send)

# print the reply to one call
def call(+name: String, text: String) -> IO(Unit):
  IO.bind(Rpc.Out, Unit, run(api(), name, Maybe.default(&2, Value.Json,
    Json.parse(text), Json.obj([]))),
    out => IO.print(Json.print(Server.ran("2025-06-18", Json.num("1"), out))))

# the mode the arguments name
@unsafe def mode(args: List<String>) -> IO(Unit):
  match args:
    case _prog <> "list" <> _more:
      IO.print(Json.print(Server.list(api.srv(api()))))
    case _prog <> "call" <> name <> text <> _more:
      call(name, text)
    case _prog <> "http" <> port <> count <> _more:
      Mcp.http.serve_from(~Api, ~api.srv, ~(c => n => a => run(c, n, a)), ~"/mcp",
        ~[], api(), ("127.0.0.1", Maybe.default(&2, U32, U32.read(port), 8000)),
        Maybe.default(&2, U32, U32.read(count), 1), 0)
    case other:
      IO.print_err("usage: openapi list | openapi call NAME ARGS | openapi http PORT N")

@unsafe def main() -> IO(Unit):
  IO.bind(List<String>, Unit, IO.args(), mode)
