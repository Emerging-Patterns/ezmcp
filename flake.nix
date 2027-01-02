{
  description = "ezmcp: Model Context Protocol for Bend 2";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  # bendlang/bend's flake at the commit that packages 2.0.41 (the v2.0.41 tag
  # may still package 2.0.40)
  inputs.bend = {
    url = "github:bendlang/bend/24cb8940881f80e3123d868f57f18c60592c7a8b";
    inputs.nixpkgs.follows = "nixpkgs";
  };
  inputs.ez = {
    url = "github:Emerging-Patterns/ez";
    inputs.nixpkgs.follows = "nixpkgs";
    inputs.bend.follows = "bend";
  };

  outputs = { self, nixpkgs, ... }@inputs:
    let
      systems = [ "x86_64-linux" "aarch64-linux" "aarch64-darwin" ];
      forEach = nixpkgs.lib.genAttrs systems;
      outputsFor = system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          version = "0.22.0"; # x-release-please-version
          ez = inputs.ez.lib.${system};
          ezBin = inputs.ez.packages.${system}.default;
          bend = inputs.bend.packages.${system}.default;
          bolt = ez.toolPackage { name = "bolt"; src = self; inherit bend; wrapFlags = ez.rtsFlags bend [ "--gpu" "off" ]; };
          bend-cc = ez.bend-cc;
          llvm = pkgs.llvmPackages_19;
          # the MCP conformance suite, built from its own lock file: the check
          # that runs it needs no network
          suite = pkgs.buildNpmPackage {
            pname = "mcp-conformance";
            version = "0.2.0";
            src = pkgs.fetchFromGitHub {
              owner = "modelcontextprotocol";
              repo = "conformance";
              rev = "v0.2.0";
              hash = "sha256-d83EwPiDPfO3r15Dp+faK1+wGvs6FEPFW+CRW+jSc98=";
            };
            npmDepsHash = "sha256-cCvRvZbbIJ9WufwGeCwfPK8P35KVSTaz5G+Aina2f1I=";
          };
        in {
          packages = {
            inherit bend bend-cc;
            ez = ezBin;
            inherit bolt;
          };

          checks = {
            # A program may hold two versions of this package, when one of its
            # dependencies imports another version than it does. Both copies
            # of the foreign C are then in one file, and have to compile there.
            two-copies = pkgs.runCommand "ezmcp-two-copies" {
              nativeBuildInputs = [ bend pkgs.llvmPackages_19.clang ];
              BEND_LIB = ez.bendLib ./ez.lock.toml;
              BEND_NO_TELEMETRY = "1";
            } ''
              export HOME=$TMPDIR
              for copy in one two; do mkdir $copy; cp -r ${self}/src $copy/src; done
              cat > main.bend <<'EOF'
              import Base
              import ./one/src/io.bend as One
              import ./two/src/io.bend as Two

              def main() -> IO(Unit):
                do IO<Unit>:
                  a : Result<&1, &1, U32 & String, List<&2, U32>> <- One.ezmcp.stdin(1)
                  b : Result<&1, &1, U32 & String, List<&2, U32>> <- Two.ezmcp.stdin(1)
                  IO.print("both")
              EOF
              bend main.bend -o main.c
              test "$(grep -c '^  io_eff(CID_\(one\|two\)_' main.c)" = 2
              clang -std=c11 -fsyntax-only -Wno-unused-command-line-argument main.c
              touch $out
            '';
            proofs = ez.mkProofs { ez = ezBin; src = self; };
            # examples/demo on the C lane, over stdio and over HTTP on loopback:
            # initialize, notifications/initialized, tools/list, tools/call (a
            # result, a tool error, an unknown tool, a runner's protocol error)
            # and a body that is not JSON,
            # under 2025-06-18; then a 2025-03-26 session (a batch, a tool result
            # with no structuredContent) and a revision ezmcp does not speak;
            # then the context-carrying serves over both transports (examples/demo
            # with a prefix), the HTTP one stopping after its connection limit;
            # then examples/openapi lists a document's tools, turns calls into
            # requests and serves them with serve_from;
            # then examples/client runs a session against it. A smoke run, not
            # evidence for any guarantee.
            smoke = pkgs.runCommand "ezmcp-smoke" {
              nativeBuildInputs = [ bend llvm.clang pkgs.curl ];
              BEND_LIB = ez.bendLib ./ez.lock.toml;
              BEND_NO_TELEMETRY = "1";
            } ''
              # whether what is piped in has a line that grep finds. All of it is
              # read first: `grep -q` stops at its find, and with pipefail a
              # writer that has more to say then fails a check that is right
              has() {
                local all
                all=$(cat)
                grep -q "$@" <<< "$all" || { echo "not found: $*" >&2; return 1; }
              }
              export HOME=$TMPDIR CC=${llvm.clang}/bin/clang
              cp -r ${self} src && chmod -R u+w src && cd src/examples/demo
              bend main.bend -o demo
              init='{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"smoke","version":"1"}}}'
              note='{"jsonrpc":"2.0","method":"notifications/initialized"}'
              list='{"jsonrpc":"2.0","id":2,"method":"tools/list"}'
              add='{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"add","arguments":{"a":2,"b":40}}}'
              bad='{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"add","arguments":{"a":"x"}}}'
              nope='{"jsonrpc":"2.0","id":5,"method":"tools/call","params":{"name":"nope"}}'
              refused='{"jsonrpc":"2.0","id":6,"method":"tools/call","params":{"name":"echo","arguments":{"text":3}}}'
              check() {
                echo "$1" | has -F '"id":1,"result":{"protocolVersion":"2025-06-18","capabilities":{"tools":{"listChanged":false}}' || exit 1
                echo "$1" | has -F '"name":"add","description":"Add two integers"' || exit 1
                echo "$1" | has -F '"id":3,"result":{"content":[{"type":"text","text":"{\"sum\":42}"}],"structuredContent":{"sum":42},"isError":false}' || exit 1
                echo "$1" | has -F '"id":4,"result":{"content":[{"type":"text","text":"add: a and b must be non-negative integers"}],"isError":true}' || exit 1
                echo "$1" | has -F '"id":5,"error":{"code":-32602,"message":"Unknown tool: nope"}' || exit 1
                echo "$1" | has -F '"id":null,"error":{"code":-32700,"message":"Parse error"}' || exit 1
                echo "$1" | has -F '"id":6,"error":{"code":-32602,"message":"echo: text must be a string"}' || exit 1
              }
              got=$(printf '%s\n' "$init" "$note" "" "$list" "$add" "$bad" "$nope" '{oops' "$refused" | ./demo stdio)
              echo "$got"
              [ "$(echo "$got" | wc -l)" = 7 ] || exit 1
              check "$got"
              old='{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-03-26","capabilities":{},"clientInfo":{"name":"smoke","version":"1"}}}'
              batch='[{"jsonrpc":"2.0","method":"notifications/initialized"},{"jsonrpc":"2.0","id":7,"method":"tools/call","params":{"name":"add","arguments":{"a":1,"b":2}}},{"jsonrpc":"2.0","id":8,"method":"ping"}]'
              got=$(printf '%s\n' "$old" "$batch" '[]' | ./demo stdio)
              echo "$got"
              echo "$got" | has -F '"protocolVersion":"2025-03-26"' || exit 1
              echo "$got" | has -xF '[{"jsonrpc":"2.0","id":7,"result":{"content":[{"type":"text","text":"{\"sum\":3}"}],"isError":false}},{"jsonrpc":"2.0","id":8,"result":{}}]' || exit 1
              echo "$got" | has -F '"id":null,"error":{"code":-32600,"message":"Invalid Request: empty batch"}' || exit 1
              got=$(printf '%s\n' "$init" "$batch" | ./demo stdio)
              echo "$got" | has -F '"id":null,"error":{"code":-32600,"message":"Invalid Request: not a JSON-RPC object"}' || exit 1
              # a client waits for each reply before its next message, so a
              # reply is out before the server waits for more, on the C lane
              # and on the JS one
              for lane in "./demo stdio" "bend main.bend stdio"; do
                coproc talk { $lane; }
                pid=$talk_PID
                for id in 1 2; do
                  echo '{"jsonrpc":"2.0","id":'$id',"method":"ping"}' >&''${talk[1]}
                  read -r -t 60 line <&''${talk[0]} || exit 1
                  echo "$line"
                  [ "$line" = '{"jsonrpc":"2.0","id":'$id',"result":{}}' ] || exit 1
                done
                eval "exec ''${talk[1]}>&-"
                wait $pid || exit 1
              done
              ./demo http 18765 100 &
              demo=$!
              for i in $(seq 50); do curl -s -o /dev/null http://127.0.0.1:18765/ && break; sleep 0.1; done
              post() {
                curl -s -w ' %{http_code}\n' -H 'Content-Type: application/json' \
                  -H 'Accept: application/json, text/event-stream' \
                  -H "MCP-Protocol-Version: ''${2:-2025-06-18}" -d "$1" http://127.0.0.1:18765/mcp
              }
              bare() {
                curl -s -w ' %{http_code}\n' -H 'Content-Type: application/json' \
                  -H 'Accept: application/json, text/event-stream' -d "$1" http://127.0.0.1:18765/mcp
              }
              http=$(for b in "$init" "$note" "$list" "$add" "$bad" "$nope" '{oops' "$refused"; do post "$b"; done)
              echo "$http"
              check "$http"
              echo "$http" | has -x ' 202' || exit 1
              echo "$http" | has 'Parse error"}} 400$' || exit 1
              [ "$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:18765/mcp)" = 405 ] || exit 1
              b=$(bare "$batch"); echo "$b"
              echo "$b" | has -F '{"jsonrpc":"2.0","id":7,"result":{"content":[{"type":"text","text":"{\"sum\":3}"}],"isError":false}}' || exit 1
              echo "$b" | has '}] 200$' || exit 1
              [ "$(bare '[{"jsonrpc":"2.0","method":"notifications/initialized"}]')" = ' 202' ] || exit 1
              post "$add" 2025-11-25 | has -F '"structuredContent":{"sum":42}' || exit 1
              post "$add" 2026-07-28 | has ' 400$' || exit 1
              kill $demo
              # the context-carrying serves hand the prefix to the runner
              echo1='{"jsonrpc":"2.0","id":9,"method":"tools/call","params":{"name":"echo","arguments":{"text":"hi"}}}'
              printf '%s\n' "$echo1" | ./demo stdio '> ' | has -F '"text":"> hi"' || exit 1
              ./demo http 18766 3 'H: ' &
              ctxd=$!
              for i in $(seq 50); do curl -s -o /dev/null http://127.0.0.1:18766/ && break; sleep 0.1; done
              curl -s -H 'MCP-Protocol-Version: 2025-06-18' -d "$echo1" http://127.0.0.1:18766/mcp | has -F '"text":"H: hi"' || exit 1
              [ "$(curl -s -o /dev/null -w '%{http_code}' -d '{oops' http://127.0.0.1:18766/mcp)" = 400 ] || exit 1
              wait $ctxd
              ./demo http 18765 100 &
              demo=$!
              for i in $(seq 50); do curl -s -o /dev/null http://127.0.0.1:18765/ && break; sleep 0.1; done
              # examples/openapi: an OpenAPI document as a tool table, a call
              # checked and turned into its request, served with serve_from
              cd ../openapi
              bend main.bend -o openapi
              ./openapi list | has -F '{"name":"get_pet","description":"One pet","inputSchema":{"type":"object","properties":{"pet_id":{"type":"integer"}' || exit 1
              ./openapi list | has -F '"name":{"type":["string","null"]},"age":{"type":"integer"}},"required":["name"],"description":"The JSON request body."}' || exit 1
              ./openapi list | has -F '{"name":"PostPets","description":"Executes POST /pets"' || exit 1
              ./openapi call get_pet '{"pet_id":7,"fields":["a b","c"],"X-Trace":"t1"}' | has -F '"text":"GET /pets/7?fields=a+b&fields=c\nAccept: application/json\nx-trace: t1"' || exit 1
              ./openapi call pets_update '{"pet_id":5,"requestBody":{"name":"Rex"}}' | has -F '"text":"PUT /pets/5\nAccept: application/json\nContent-Type: application/json\n\n{\"name\":\"Rex\"}"' || exit 1
              ./openapi call get_pet '{}' | has -F '"error":{"code":-32602,"message":"Invalid arguments for tool '"'"'get_pet'"'"': pet_id: Required"}' || exit 1
              ./openapi http 18767 2 &
              oa=$!
              for i in $(seq 50); do curl -s -o /dev/null http://127.0.0.1:18767/ && break; sleep 0.1; done
              curl -s -H 'MCP-Protocol-Version: 2025-06-18' -d '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"get_pet","arguments":{"pet_id":1}}}' http://127.0.0.1:18767/mcp | has -F '"text":"GET /pets/1\nAccept: application/json"' || exit 1
              wait $oa
              cd ../client
              bend main.bend -o client
              ses=$(./client http://127.0.0.1:18765/mcp add '{"a":5,"b":6}')
              echo "$ses"
              echo "$ses" | has -x 'initialized accepted: True' || exit 1
              echo "$ses" | has -F 'got 3 {"content":[{"type":"text","text":"{\"sum\":11}"}]' || exit 1
              kill $demo
              touch $out
            '';
            # examples/conformance against the suite's server scenarios, at the
            # revision ezmcp speaks. The check fails on a failure that
            # tests/conformance-expected.yml does not list, and on a listed
            # scenario that passes.
            conformance = pkgs.runCommand "ezmcp-conformance" {
              nativeBuildInputs = [ bend llvm.clang pkgs.curl suite ];
              BEND_LIB = ez.bendLib ./ez.lock.toml;
              BEND_NO_TELEMETRY = "1";
            } ''
              export HOME=$TMPDIR
              cp -r ${self} src; chmod -R u+w src; cd src/examples/conformance
              bend main.bend -o conformance
              ./conformance 18795 &
              server=$!
              for i in $(seq 50); do curl -s -o /dev/null http://127.0.0.1:18795/ && break; sleep 0.1; done
              conformance server --url http://127.0.0.1:18795/mcp --spec-version 2025-11-25 \
                --expected-failures ${./tests/conformance-expected.yml}
              kill $server
              touch $out
            '';
            lint = ez.mkLint { src = self; };
            docs = ez.mkDocCheck { src = self; };
          };

          devShells.default = ez.mkShell {
            src = self;
            packages = [
              bend
              bend-cc
              ezBin
            ];
          };
        };
      perSystem = forEach outputsFor;
      each = name: forEach (system: perSystem.${system}.${name});
    in {
      packages = each "packages";
      checks = each "checks";
      devShells = each "devShells";
    };
}
