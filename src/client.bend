# ezmcp/src/client: an MCP client's messages and how it reads replies, with
# no IO. src/io.bend POSTs them over ezhttp.
import Base
import ezjson@1.14.0.0/main.bend as Json
import ezjson@1.14.0.0/src/value.bend as Value
import ezhttp@0.59.0.0/src/http.bend as Http
import ./rpc.bend as Rpc
import ./server.bend as Server
import ./sse.bend as Sse

# the params of initialize: the latest revision, no client capabilities,
# and the client's name and version (basic/lifecycle#initialization)
def init.params(name: String, version: String) -> Value.Json:
  Json.obj([("protocolVersion", Json.str(Server.latest())),
    ("capabilities", Json.obj([])),
    ("clientInfo", Json.obj([("name", Json.str(name)),
      ("version", Json.str(version))]))])

# the initialize request
def initialize(id: Value.Json, name: String, version: String) -> Value.Json:
  Rpc.request(id, "initialize", init.params(name, version))

# the notification a client sends once initialize succeeded
def initialized() -> Value.Json:  # noqa: L001 closed constant; notice_no_id holds for every notification
  Rpc.notice("notifications/initialized", Json.obj([]))

# a tools/list request
def tools(id: Value.Json) -> Value.Json:
  Rpc.request(id, "tools/list", Json.obj([]))

# a tools/call request
def call(id: Value.Json, name: String, args: Value.Json) -> Value.Json:
  Rpc.request(id, "tools/call",
    Json.obj([("name", Json.str(name)), ("arguments", args)]))

# the headers of every POST: a JSON body, both reply types accepted, and
# the negotiated revision once there is one (empty before initialize)
def headers(+version: String) -> List<&2, Http.Header>:
  Bool.pick(List<&2, Http.Header>, String.is_empty(version),
    [Http.H{"Content-Type", "application/json"},
      Http.H{"Accept", "application/json, text/event-stream"}],
    [Http.H{"Content-Type", "application/json"},
      Http.H{"Accept", "application/json, text/event-stream"},
      Http.H{"MCP-Protocol-Version", version}])

# whether a Content-Type is an event stream
def is.sse(+ctype: String) -> Bool:
  String.starts_with(String.to_lower(String.trim(ctype)), "text/event-stream")

def first.at(got: Rpc.Reply, next: Rpc.Reply -> Rpc.Reply) -> Rpc.Reply:
  match got:
    case Rpc.Unread{why}:
      next(Rpc.Unread{why})
    case other:
      other

# the first of a stream's messages that is a reply; the server may send
# notifications and requests of its own beside it. With none, `last`, or
# why the last message is no reply
def first(messages: List<&2, String>, last: Rpc.Reply) -> Rpc.Reply:
  match messages:
    case []:
      last
    case one <> +rest:
      first.at(Rpc.read(one), why => first(rest, why))

# what a reply's body says: an event stream's first reply, else the body
# read as one
def body(sse: Bool, text: String) -> Rpc.Reply:
  match sse:
    case True{}:
      first(Sse.messages(text), Rpc.Unread{"the event stream has no message"})
    case False{}:
      Rpc.read(text)

def took.ok(+ctype: String, text: String, ok: Bool, +status: U32) -> Rpc.Reply:
  match ok:
    case True{}:
      body(is.sse(ctype), text)
    case False{}:
      Rpc.Unread{"HTTP " ++ U32.show(status) ++ ": " ++ text}

# what an HTTP reply to a request says: a 200 is read as JSON or as an event
# stream by its Content-Type; any other status is unread
def took(+status: U32, ctype: String, text: String) -> Rpc.Reply:
  took.ok(ctype, text, U32.is_eq(status, 200), status)

# whether an HTTP reply to a notification accepted it: any 2xx
def accepted(+status: U32) -> Bool:  # noqa: L001 only src/io.bend calls it (trusted in src/io.bend)
  Bool.and(U32.is_ge(status, 200), U32.is_lt(status, 300))

# the revision an initialize result names, "" when it names none
def version(result: Value.Json) -> String:
  Maybe.default(&2, String, Json.as_str(Json.get(result, "protocolVersion")),
    "")
