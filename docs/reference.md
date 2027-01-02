# ezmcp reference

## Server API

`ezmcp` handles `initialize`, `ping`, and `tools/list` automatically, validates unknown tools and non-object arguments, and invokes your runner (`String -> Json -> IO(Rpc.Out)`) for matching tool calls.

- Return `Mcp.ok(result)` for tool results (`Mcp.result.text`, `Mcp.result.json`, `Mcp.result.error`, or `Mcp.result`).
- Return `Mcp.refuse.params(msg)` (-32602), `Mcp.refuse.internal(msg)` (-32603), or `Mcp.refuse(code, msg)` for JSON-RPC errors.

| Name | Type | What it does |
| :--- | :--- | :--- |
| `tool(name, description, input_schema)` | `Server.ToolSpec` | Tool table entry |
| `server(name, version, instructions, tools)` | `Server.Server` | Server definition (`""` for no instructions) |
| `ok(result)` | `Rpc.Out` | Runner success answer |
| `refuse(code, message)` | `Rpc.Out` | JSON-RPC error answer |
| `refuse.params(message)` | `Rpc.Out` | Refuse with `-32602 Invalid params` |
| `refuse.internal(message)` | `Rpc.Out` | Refuse with `-32603 Internal error` |
| `result.text(s)` | `Json` | Single text content block |
| `result.error(s)` | `Json` | Failed tool result (`isError: true`) |
| `result.json(v)` | `Json` | Structured content (for objects) + JSON text block |
| `result(blocks, is_error)` | `Json` | Tool result from arbitrary content blocks |
| `text(s)` | `Json` | Text content block |
| `http.serve_forever(~run, ~srv, ~path, ~origins, host, port)` | `IO(Unit)` | Serve HTTP until stopped (`@unsafe`) |
| `http.serve(~run, ~srv, ~path, ~origins, host, port, limit)` | `IO(Unit)` | Serve `limit` HTTP connections |
| `http.handle(~run, ~srv, ~path, ~origins, req)` | `IO(Http.Reply)` | Mount inside an `ezhttp` server |
| `http.decide(srv, path, origins, req)` | `Web.Web` | Pure transport decision for one request |
| `stdio.serve(~run, ~srv)` | `IO(Unit)` | Serve stdin/stdout until EOF (`@unsafe`; log to stderr only) |
| `http.serve_forever_with` / `serve_with` / `handle_with` / `stdio.serve_with` | `IO(...)` | Pass runtime context `ctx: C` and concurrency cap `max` (`0` = unlimited) |
| `http.serve_forever_from` / `serve_from` / `handle_from` | `IO(...)` | Build `Server` dynamically from `ctx` on each request |
| `step(srv, rev, text)` / `turn(srv, rev, text)` / `ran(rev, id, out)` | `...` | Low-level pure state machine for custom transports |
| `batch.reply(replies)` | `Maybe<Json>` | 2025-03-26 JSON-RPC batch response |
| `latest()` / `revisions()` | `String` / `List<String>` | Latest revision (`"2025-11-25"`) and supported revisions |

### Context & dynamic servers

Pass runtime values (env vars, CLI args, base URLs) using `_with` variants (taking `(host, port)` as a pair and `max` concurrency):

<!--- group doccmd[all]: start -->

<!--- invisible-code-block: bend
import Base
import ezmcp@X.Y.Z.0/main.bend as Mcp
import ezmcp@X.Y.Z.0/src/rpc.bend as Rpc
import ezmcp@X.Y.Z.0/src/server.bend as Server
import ezjson@1.15.0.0/main.bend as Json
import ezjson@1.15.0.0/src/value.bend as Value

def srv() -> Server.Server:
  Mcp.server("greeter", "0.1.0", "", [])

def run(base: String, _tool: String, _args: Value.Json) -> IO(Rpc.Out):
  IO.pure(Rpc.Out, Mcp.ok(Mcp.result.text(base)))
-->

```bend
@unsafe def serve(base: String) -> IO(Unit):
  Mcp.http.serve_forever_with(~String, ~run, ~srv(), ~"/mcp", ~[],
    base, ("127.0.0.1", 8000), 0)
```

<!--- group doccmd[all]: end -->

If the tool table itself is loaded at startup, use `_from`:

<!--- group doccmd[all]: start -->

<!--- invisible-code-block: bend
import Base
import ezmcp@X.Y.Z.0/main.bend as Mcp
import ezmcp@X.Y.Z.0/src/rpc.bend as Rpc
import ezmcp@X.Y.Z.0/src/server.bend as Server
import ezjson@1.15.0.0/main.bend as Json
import ezjson@1.15.0.0/src/value.bend as Value

type Api is Data:
  Api{title: String}

def api.srv(api: Api) -> Server.Server:
  Api{title} = api
  Mcp.server(title, "0.1.0", "", [])

def run(api: Api, _tool: String, _args: Value.Json) -> IO(Rpc.Out):
  Api{title} = api
  IO.pure(Rpc.Out, Mcp.ok(Mcp.result.text(title)))
-->

```bend
@unsafe def serve(api: Api) -> IO(Unit):
  Mcp.http.serve_forever_from(~Api, ~api.srv, ~run, ~"/mcp", ~[], api,
    ("0.0.0.0", 3000), 0)
```

<!--- group doccmd[all]: end -->

### Protocol revisions & security

- Speaks `2025-03-26`, `2025-06-18`, and `2025-11-25`.
- Over HTTP, POST returns `200` JSON (or `202` for notifications), GET/DELETE return `405`, other paths `404`, unsupported `MCP-Protocol-Version` returns `400`.
- `Origin` is restricted to localhost (`localhost`, `127.0.0.1`, `[::1]`) plus `origins` (`403` otherwise) to prevent DNS rebinding. Bind `127.0.0.1` unless behind an authenticating proxy.

## OpenAPI adapter

`src/openapi.bend` turns an OpenAPI 3.0/3.1 JSON document into MCP tools and converts tool calls into HTTP requests. Two functions are a whole server of a document:

<!--- group doccmd[all]: start -->

<!--- invisible-code-block: bend
import Base
import ezmcp@X.Y.Z.0/main.bend as Mcp
import ezmcp@X.Y.Z.0/src/rpc.bend as Rpc
import ezmcp@X.Y.Z.0/src/server.bend as Server
import ezmcp@X.Y.Z.0/src/openapi.bend as Openapi
import ezhttp@0.62.0.0/src/http.bend as Http
import ezjson@1.15.0.0/main.bend as Json
import ezjson@1.15.0.0/src/value.bend as Value

def send(
  _method: String,
  _target: String,
  _headers: List<&2, Http.Header>,
  _body: String
) -> IO(Http.Reply):
  IO.pure(Http.Reply, Http.Reply{200, [], "{}"})
-->

```bend
# name and version from its info, a tool per operation
def srv(doc: Value.Json) -> Server.Server:
  Mcp.openapi.server(doc, "")

def ops(doc: Value.Json) -> List<&2, Openapi.Op>:
  Mcp.openapi.ops(doc)

def run(ops: List<&2, Openapi.Op>, name: String, args: Value.Json) -> IO(Rpc.Out):
  Mcp.openapi.run(ops, name, args, send)
```

<!--- group doccmd[all]: end -->

`send` is yours: `String -> String -> List<&2, Http.Header> -> String -> IO(Http.Reply)`, the method, target, header fields and body (`""` for none) of the request, sent with ezhttp's client or answered by your own routes. `openapi.run` answers by the reply:

| The reply | The call's answer |
| :--- | :--- |
| status 200 to 299, a JSON object | a tool result with `structuredContent` |
| status 200 to 299, anything else | a tool result of the body's text |
| any other status | a failed result (`isError: true`) of the body's text |
| torn | `-32603` |

An unknown name, arguments that do not fit the input schema and a path they do not fill are refused with `-32602`, and `send` is not called.

For more than that, use the steps: `openapi.tool(op)`, `openapi.check(op, args)`, `openapi.call(op, args)`, which builds `Send{method, target, headers, body}` (or `Unfilled{path}`), and `openapi.renamed(op, name)`. See `examples/openapi/`.

## Client

<!--- group doccmd[all]: start -->

<!--- invisible-code-block: bend
import Base
import ezmcp@X.Y.Z.0/main.bend as Mcp
import ezmcp@X.Y.Z.0/src/rpc.bend as Rpc
import ezmcp@X.Y.Z.0/src/server.bend as Server
import ezjson@1.15.0.0/main.bend as Json
import ezjson@1.15.0.0/src/value.bend as Value
-->

```bend
def hello(url: String) -> IO(Rpc.Reply):
  Mcp.client.ask(url, "", 30000,
    Mcp.client.initialize(Json.num("1"), "my-client", "0.1.0"))
```

<!--- group doccmd[all]: end -->

- `client.ask(url, version, timeout_ms, msg)` returns `Rpc.Got{id, result}`, `Rpc.Refused{id, code, message}`, or `Rpc.Unread{why}` (handles JSON and SSE replies).
- `client.tell` sends notifications.
- Message builders: `client.initialize`, `client.initialized()`, `client.tools(id)`, `client.call(id, name, args)`, `client.version(result)`.
- HTTPS loads OpenSSL 3 at runtime (`BEND_LIBSSL` overrides `libssl.so.3`).

## Examples

```bash
git clone https://github.com/Emerging-Patterns/ezmcp
cd ezmcp && nix develop
ez fetch
cd examples/demo && bend main.bend -o demo
./demo stdio                    # or: ./demo http 8000
```

- `examples/demo` — `echo` and `add` tools
- `examples/client` — CLI client against any streamable HTTP endpoint
- `examples/conformance` — MCP conformance suite server
- `examples/openapi` — OpenAPI-backed server

Build examples on the C lane (`-o`).

## Guarantees & dependencies

- Proved guarantees live under [laws/](../laws/) and [proofs/](../proofs/), imported by [LAWS.bend](../LAWS.bend) and checked by `nix flake check` (`bend PROOF.bend` + bolt).
- Not implemented: resources, prompts, logging, completions, sampling, elicitation, roots, progress, cancellation, server SSE streams, sessions, pagination, and authorization.
- To share a single copy of `ezjson` / `ezhttp` in your project lock, match the versions pinned in [ez.toml](../ez.toml).
- MIT License — see [LICENSE](../LICENSE).
