# ezmcp: Model Context Protocol servers and clients for Bend 2, revisions
# 2025-03-26, 2025-06-18 and 2025-11-25
#
# A server is a name, a version, instructions and a tool table; a runner
# (String -> Json -> IO(Rpc.Out)) runs a tool by name on its arguments and
# answers `ok` of a tool result, or `refuse` with a JSON-RPC error. ezmcp serves it over streamable HTTP (on ezhttp)
# or stdio, and answers initialize, ping, tools/list and tools/call itself.
# The client side builds requests and reads replies over HTTP. This file is
# the whole public interface; everything under src/ is internal, except the
# types src/server.bend, src/rpc.bend and src/web.bend name.
import Base
import ezjson@1.14.0.0/src/value.bend as Value
import ezhttp@0.60.0.0/src/http.bend as Http
import ./src/rpc.bend as Rpc
import ./src/server.bend as Server
import ./src/web.bend as Web
import ./src/client.bend as Client
import ./src/io.bend as Io
import ./src/openapi.bend as Openapi

# --- servers ---

# a tool: its name, a description for the model, and the JSON Schema of its
# arguments (an object schema)
def tool(name: String, description: String, input: Value.Json) -> Server.ToolSpec:  # noqa: L001 ToolSpec constructor
  Server.ToolSpec{name, description, input}

# a server: name and version (serverInfo), instructions for the client ("" for
# none), and its tools in the order tools/list shows them
def server(  # noqa: L001 the Server.Server constructor
  name: String,
  version: String,
  instructions: String,
  tools: List<&2, Server.ToolSpec>
) -> Server.Server:
  Server.Server{name, version, instructions, tools}

# the latest protocol revision ezmcp speaks
def latest() -> String:  # noqa: L001 re-export of Server.latest
  Server.latest()

# the protocol revisions ezmcp speaks, oldest first
def revisions() -> List<&2, String>:  # noqa: L001 re-export of Server.revisions
  Server.revisions()

# what a server does with one message's text, read by revision `rev`: Quiet
# (send nothing), Send or Fault (send this reply; a Fault is a message it
# could not accept), Run (run a tool, then send `ran` of its result), or,
# under 2025-03-26, Batch (do each of its acts, then send `batch.reply` of
# their replies). For a transport of your own
def step(srv: Server.Server, rev: String, text: String) -> Server.Act:  # noqa: L001 re-export of Server.step
  Server.step(srv, rev, text)

# `step`'s act, and the revision a stream's next message is read by: the one
# an initialize was answered with, else `rev`. For a stream transport of your
# own, which starts at `latest()`
def turn(srv: Server.Server, rev: String, text: String) -> Server.Turn:  # noqa: L001 re-export of Server.turn
  Server.turn(srv, rev, text)

# the reply to a tool call with this id under revision `rev`, once the
# runner answered (2025-03-26 leaves structuredContent out)
def ran(rev: String, id: Value.Json, out: Rpc.Out) -> Value.Json:  # noqa: L001 re-export of Server.ran
  Server.ran(rev, id, out)

# what a batch sends back, from its acts' replies in order (None for an act
# with none): nothing when none has one, else their array
def batch.reply(replies: List<&2, Maybe<&2, Value.Json>>) -> Maybe<&2, Value.Json>:
  Server.batch.reply(replies)

# --- what a runner answers ---
#
# Trusted, not proved: the runner validates its inputs and answers a tool
# result or a protocol error. `server/tools#security-considerations`:
# "Servers **MUST**: Validate all tool inputs; Implement proper access
# controls; Rate limit tool invocations; Sanitize tool outputs." ezmcp
# checks that the tool exists and that its arguments are an object
# (laws/KnownToolCallsRun.bend, laws/UnknownToolsRefused.bend,
# laws/BadToolArgumentsRefused.bend); validating the arguments against the
# input schema, access control, rate limits and the tool's output are the
# runner's, which answers `ok` of a `CallToolResult` (built with `result`,
# `result.text`, `result.error` or `result.json`), or `refuse` with a
# protocol error, choosing between the two as `server/tools#error-handling`
# describes for the revision. It is the caller's code, which ezmcp does not
# see.

# a runner's answer for a tool that ran: its tool result, which may itself
# report a failure with `isError` (`result.error`)
def ok(result: Value.Json) -> Rpc.Out:  # noqa: L001 the Rpc.Ok constructor
  Rpc.Ok{result}

# a runner's answer for a call it refuses as a protocol error: a JSON-RPC
# error with this code and message instead of a tool result
# (server/tools#error-handling)
def refuse(code: Rpc.Code, message: String) -> Rpc.Out:  # noqa: L001 the Rpc.Err constructor
  Rpc.Err{code, message}

# refuse with -32602 Invalid params, as for arguments that do not match the
# tool's input schema
def refuse.params(message: String) -> Rpc.Out:
  Rpc.Err{Rpc.InvalidParams{}, message}

# refuse with -32603 Internal error, as for a server that cannot run the tool
def refuse.internal(message: String) -> Rpc.Out:
  Rpc.Err{Rpc.InternalError{}, message}

# --- tool results ---

# a text content block
def text(text2: String) -> Value.Json:  # noqa: L001 re-export of Server.text
  Server.text(text2)

# a tool result from content blocks; is_error flags a tool that failed, so
# the model sees the failure (server/tools#error-handling)
def result(blocks: List<&2, Value.Json>, is_error: Bool) -> Value.Json:  # noqa: L001 re-export of Server.result
  Server.result(blocks, is_error)

# a tool result of one text block
def result.text(text: String) -> Value.Json:
  Server.result([Server.text(text)], False{})

# a failed tool's result: one text block, isError true
def result.error(text: String) -> Value.Json:
  Server.result([Server.text(text)], True{})

# a tool result with an object as structured content, and its JSON text as a
# text block; any other value (an array, say) is the text block alone, since
# structured content is an object, and so is the result a 2025-03-26 client
# gets
def result.json(val: Value.Json) -> Value.Json:
  Server.structured(val, False{})

# --- streamable HTTP ---

# what the HTTP transport decides for one request to an endpoint at `path`
# that allows the browser origins listed: a reply now, or a tool to run
def http.decide(
  srv: Server.Server,
  path: String,
  origins: List<&2, String>,
  req: Http.Request
) -> Web.Web:
  Web.decide(srv, path, origins, req)

# one request to the MCP endpoint at `path`, as an ezhttp IO handler, for a
# server that serves other paths too
def http.handle(
  ~run: String -> Value.Json -> IO(Rpc.Out),
  ~srv: Server.Server,
  ~path: String,
  ~origins: List<&2, String>,
  req: Http.Request
) -> IO(Http.Reply):
  Io.http.handle(run, srv, path, origins, req)

# serve the endpoint on host:port for `limit` connections, each on its own
# fork with no limit on how many at once, then stop once every connection is
# closed
def http.serve(
  ~run: String -> Value.Json -> IO(Rpc.Out),
  ~srv: Server.Server,
  ~path: String,
  ~origins: List<&2, String>,
  host: String,
  port: U32,
  limit: U32
) -> IO(Unit):
  Io.http.serve(run, srv, path, origins, host, port, limit)

# serve the endpoint on host:port until the process is stopped, each
# connection on its own fork with no limit on how many at once
@unsafe def http.serve_forever(
  ~run: String -> Value.Json -> IO(Rpc.Out),
  ~srv: Server.Server,
  ~path: String,
  ~origins: List<&2, String>,
  host: String,
  port: U32
) -> IO(Unit):
  Io.http.serve_forever(run, srv, path, origins, host, port)

# --- with a context ---
#
# A runner passed as `~run` is a closed template, so it cannot capture a
# value read at run time (arguments, environment, a base URL). These take a
# context `ctx` of any Data type `C` and hand it to the runner on every
# call: `run(ctx, name, args)`.

# one request to the MCP endpoint at `path`, its runner given `ctx`
def http.handle_with(
  ~C: Data,
  ~run: C -> String -> Value.Json -> IO(Rpc.Out),
  ~srv: Server.Server,
  ~path: String,
  ~origins: List<&2, String>,
  +ctx: C,
  req: Http.Request
) -> IO(Http.Reply):
  Io.http.handle_with(C, run, srv, path, origins, ctx, req)

# serve the endpoint on `addr`, (host, port), for `limit` connections, its
# runner given `ctx`, each connection on its own fork and at most `max` at
# once (0: no limit; 1: one at a time), then stop once every connection is
# closed
def http.serve_with(
  ~C: Data,
  ~run: C -> String -> Value.Json -> IO(Rpc.Out),
  ~srv: Server.Server,
  ~path: String,
  ~origins: List<&2, String>,
  +ctx: C,
  addr: String & U32,
  limit: U32,
  max: U32
) -> IO(Unit):
  Io.http.serve_with(C, run, srv, path, origins, ctx, addr, limit, max)

# serve the endpoint on `addr`, (host, port), its runner given `ctx`, each
# connection on its own fork and at most `max` at once (0: no limit; 1: one
# at a time), until the process is stopped
@unsafe def http.serve_forever_with(
  ~C: Data,
  ~run: C -> String -> Value.Json -> IO(Rpc.Out),
  ~srv: Server.Server,
  ~path: String,
  ~origins: List<&2, String>,
  +ctx: C,
  addr: String & U32,
  max: U32
) -> IO(Unit):
  Io.http.serve_forever_with(C, run, srv, path, origins, ctx, addr, max)

# --- with the server in the context ---
#
# A server built at run time (from an OpenAPI document read at startup,
# say) cannot be a `~srv` either. These read it from the context, with
# `srv(ctx)`, on every request.

# one request to the MCP endpoint at `path`, its server and runner given
# `ctx`
def http.handle_from(
  ~C: Data,
  ~srv: C -> Server.Server,
  ~run: C -> String -> Value.Json -> IO(Rpc.Out),
  ~path: String,
  ~origins: List<&2, String>,
  +ctx: C,
  req: Http.Request
) -> IO(Http.Reply):
  Io.http.web(C, run, ctx, Web.decide(srv(ctx), path, origins, req))

# serve the endpoint on `addr`, (host, port), for `limit` connections, its
# server and runner given `ctx`, each connection on its own fork and at most
# `max` at once (0: no limit), then stop once every connection is closed
def http.serve_from(
  ~C: Data,
  ~srv: C -> Server.Server,
  ~run: C -> String -> Value.Json -> IO(Rpc.Out),
  ~path: String,
  ~origins: List<&2, String>,
  +ctx: C,
  addr: String & U32,
  limit: U32,
  max: U32
) -> IO(Unit):
  Io.http.serve_from(C, srv, run, path, origins, ctx, addr, limit, max)

# serve the endpoint on `addr`, (host, port), its server and runner given
# `ctx`, each connection on its own fork and at most `max` at once (0: no
# limit), until the process is stopped
@unsafe def http.serve_forever_from(
  ~C: Data,
  ~srv: C -> Server.Server,
  ~run: C -> String -> Value.Json -> IO(Rpc.Out),
  ~path: String,
  ~origins: List<&2, String>,
  +ctx: C,
  addr: String & U32,
  max: U32
) -> IO(Unit):
  Io.http.serve_forever_from(C, srv, run, path, origins, ctx, addr, max)

# serve stdin and stdout, its runner given `ctx`, until stdin ends
@unsafe def stdio.serve_with(
  ~C: Data,
  ~run: C -> String -> Value.Json -> IO(Rpc.Out),
  ~srv: Server.Server,
  +ctx: C
) -> IO(Unit):
  Io.stdio.serve_with(C, run, srv, ctx)

# --- stdio ---

# serve newline-delimited JSON-RPC on stdin and stdout until stdin ends;
# write logs with IO.print_err, never to stdout
@unsafe def stdio.serve(
  ~run: String -> Value.Json -> IO(Rpc.Out),
  ~srv: Server.Server
) -> IO(Unit):
  Io.stdio.serve(run, srv)

# --- OpenAPI ---
#
# An OpenAPI 3.0 or 3.1 document as a tool table, one tool for each
# operation, and a tool call as the HTTP request it stands for. Once the
# document is read, `openapi.server` is its server, served with
# `http.serve_forever_from`, and the runner is `openapi.run` of the
# document's `openapi.ops` and a `send` of your own, which makes the request
# (with ezhttp's client, or by a call of your own routes). `openapi.tool`,
# `openapi.check` and `openapi.call` are the steps of the two, for a server
# or a runner that does more.
#

# every operation of an OpenAPI document (a JSON value), in the order of
# its paths, each path's in the order get, put, post, delete, options,
# head, patch, trace; its local references (`#/...`) followed, one that
# leads to no parameter or body named in the tool's description, and no two
# operations with one name
def openapi.ops(doc: Value.Json) -> List<&2, Openapi.Op>:
  Openapi.ops(doc)

# the server of a document: its name and version are the document's title and
# version ("" for one it does not give), and it has each operation's tool
def openapi.server(doc: Value.Json, instructions: String) -> Server.Server:
  Openapi.server(doc, instructions)

# one call of a tool of these operations: the arguments are checked, the
# request is made and handed to `send` (method, target, header fields, body,
# "" for no body), and its reply is the answer: a status from 200 to 299 a
# tool result, structured when the body is a JSON object, any other status a
# failed result of the body's text, a torn reply -32603. A name no operation
# has, arguments that do not fit and a path they do not fill are refused with
# -32602, and `send` is not called
def openapi.run(
  ops: List<&2, Openapi.Op>,
  name: String,
  args: Value.Json,
  send: String -> String -> List<&2, Http.Header> -> String -> IO(Http.Reply)
) -> IO(Rpc.Out):
  Openapi.run(ops, name, args, send)

# an operation's tool: its name, description and input schema
def openapi.tool(op: Openapi.Op) -> Server.ToolSpec:
  Openapi.tool(op)

# an operation's tool name: its operationId as a tool name, or one made from
# its method and path; with `_2` and so on after it when an earlier operation
# has that name
def openapi.name(op: Openapi.Op) -> String:
  Openapi.name(op)

# an operation under another tool name, for a client that limits names
def openapi.renamed(op: Openapi.Op, name: String) -> Openapi.Op:
  Openapi.renamed(op, name)

# what is wrong with a call's arguments for an operation's input schema,
# when anything is: Some of the message, or None when they fit
def openapi.check(op: Openapi.Op, args: Value.Json) -> Maybe<&2, String>:
  Openapi.check(op, args)

# the request a call of an operation with these arguments stands for:
# Send{method, target, headers, body} (the target is the path and query,
# for the caller to append to the API's base URL), or Unfilled{path} when a
# path parameter has no argument, or one that is no path segment: an empty
# text, `.` or `..`, with which the URL would be another operation's
def openapi.call(op: Openapi.Op, args: Value.Json) -> Openapi.Call:
  Openapi.call(op, args)

# --- client ---

# the initialize request, naming the client
def client.initialize(
  id: Value.Json,
  name: String,
  version: String
) -> Value.Json:
  Client.initialize(id, name, version)

# the notification to send once initialize succeeded
def client.initialized() -> Value.Json:
  Client.initialized()

# a tools/list request
def client.tools(id: Value.Json) -> Value.Json:
  Client.tools(id)

# a tools/call request
def client.call(id: Value.Json, name: String, args: Value.Json) -> Value.Json:
  Client.call(id, name, args)

# what a reply's JSON text says: Got{id, result}, Refused{id, code,
# message} or Unread{why}
def client.read(text: String) -> Rpc.Reply:
  Rpc.read(text)

# the revision an initialize result names, "" when it names none
def client.version(result: Value.Json) -> String:
  Client.version(result)

# POST a request to an MCP endpoint and read its reply, JSON or an event
# stream. `version` is the negotiated revision ("" before initialize); the
# timeout bounds connecting, sending and receiving
def client.ask(
  url: String,
  version: String,
  timeout_ms: U32,
  msg: Value.Json
) -> IO(Rpc.Reply):
  Io.client.ask(url, version, timeout_ms, msg)

# POST a notification; whether the server accepted it (any 2xx)
def client.tell(
  url: String,
  version: String,
  timeout_ms: U32,
  msg: Value.Json
) -> IO(Bool):
  Io.client.tell(url, version, timeout_ms, msg)
