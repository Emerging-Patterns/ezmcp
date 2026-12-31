![ezmcp](https://raw.githubusercontent.com/Emerging-Patterns/.github/main/assets/banners/ezmcp.png)

# ezmcp

[Model Context Protocol](https://modelcontextprotocol.io/specification) servers and clients for [Bend 2](https://github.com/bendlang/bend), over streamable HTTP or stdio.

See [docs/reference.md](docs/reference.md) for the full API, OpenAPI adapter, and client.

## Install

### Bend (without ez)

Import directly from the Bend hub (`bend` fetches it on first run):

<!-- x-release-please-start-version -->
```bend
import ezmcp@0.18.0.0/main.bend as Mcp
```
<!-- x-release-please-end -->

<!-- x-release-please-start-version -->
Or pin by content hash using <https://hub.bend-lang.com/name/ezmcp@0.18.0.0>.
<!-- x-release-please-end -->

### With ez

Easily install with [`ez`](https://github.com/Emerging-Patterns/ez):

```bash
ez add Emerging-Patterns/ezmcp
```

## Usage

<!-- x-release-please-start-version -->
```bend
import Base
import ezmcp@0.18.0.0/main.bend as Mcp
import ezmcp@0.18.0.0/src/rpc.bend as Rpc
import ezmcp@0.18.0.0/src/server.bend as Server
# x-release-please-end
import ezjson@1.14.0.0/main.bend as Json
import ezjson@1.14.0.0/src/value.bend as Value

def srv() -> Server.Server:
  Mcp.server("greeter", "0.1.0", "", [
    Mcp.tool("greet", "Greet someone by name",
      Json.obj([("type", Json.str("object")),
        ("properties", Json.obj([("name",
          Json.obj([("type", Json.str("string"))]))])),
        ("required", Json.arr([Json.str("name")]))]))])

def greeting(name: Maybe<&2, String>) -> Rpc.Out:
  match name:
    case None{}:
      Mcp.refuse.params("name must be a string")
    case Some{n}:
      Mcp.ok(Mcp.result.text("Hello, " ++ n ++ "!"))

def run(_tool: String, args: Value.Json) -> IO(Rpc.Out):
  IO.pure(Rpc.Out, greeting(Json.as_str(Json.get(args, "name"))))

@unsafe def main() -> IO(Unit):
  Mcp.http.serve_forever(~run, ~srv(), ~"/mcp", ~[], "127.0.0.1", 8000)
```

Match the [ezjson](https://github.com/Emerging-Patterns/ezjson) version in `ez.toml` when constructing tool schemas and results.
