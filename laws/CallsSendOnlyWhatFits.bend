# `server/tools#security-considerations`: servers "MUST: Validate all tool
# inputs". `openapi.run(ops, name, args, send)` calls `send` exactly when
# `name` is the tool name of one of the operations, the arguments fit that
# operation's input schema (laws/ArgumentsChecked.bend) and they fill its
# path (laws/CallsBuildRequests.bend); it then calls it once, with the
# method, target, header fields and body of `openapi.call`, "" standing for
# no body, and answers what the reply becomes
# (laws/CallRepliesBecomeResults.bend). Every other call is refused with
# -32602 and `send` is not called: an unknown name as `Unknown tool: <name>`,
# arguments that do not fit with what is wrong with them, a path that cannot
# be filled with the path left over. What `send` does is the caller's
#
# also rests on: laws/ArgumentsChecked.bend
import Base
import ezhttp@0.62.0.0/src/http.bend as Http
import ezjson@1.15.0.0/src/value.bend as Value
import ../src/openapi.bend as Openapi
import ../src/rpc.bend as Rpc

# LAW: no operations have no tool of any name
law find_none:
  for name: String
  {Openapi.find([], name) == None{} : Maybe<&2, Openapi.Op>}

# LAW: the first operation of the name is found
law find_hit:
  for +op: Openapi.Op
  for rest: List<&2, Openapi.Op>
  for +name: String
  for e: {String.eq(Openapi.name(op), name) == True{} : Bool}
  {Openapi.find(op <> rest, name) == Some{op} : Maybe<&2, Openapi.Op>}

# LAW: and one of another name is passed over
law find_miss:
  for +op: Openapi.Op
  for +rest: List<&2, Openapi.Op>
  for +name: String
  for e: {String.eq(Openapi.name(op), name) == False{} : Bool}
  {Openapi.find(op <> rest, name) == Openapi.find(rest, name)
    : Maybe<&2, Openapi.Op>}

# LAW: a name no operation has is refused
law plan_unknown:
  for +ops: List<&2, Openapi.Op>
  for +name: String
  for +args: Value.Json
  for e: {Openapi.find(ops, name) == None{} : Maybe<&2, Openapi.Op>}
  {Openapi.plan(ops, name, args) == Openapi.Refused{Rpc.Err{Rpc.InvalidParams{},
    "Unknown tool: " ++ name}} : Openapi.Plan}

# LAW: arguments that do not fit are refused with what is wrong
law plan_misfit:
  for +ops: List<&2, Openapi.Op>
  for +name: String
  for +args: Value.Json
  for +op: Openapi.Op
  for +why: String
  for e: {Openapi.find(ops, name) == Some{op} : Maybe<&2, Openapi.Op>}
  for c: {Openapi.check(op, args) == Some{why} : Maybe<&2, String>}
  {Openapi.plan(ops, name, args)
    == Openapi.Refused{Rpc.Err{Rpc.InvalidParams{}, why}} : Openapi.Plan}

# LAW: a path the arguments do not fill is refused
law plan_unfilled:
  for +ops: List<&2, Openapi.Op>
  for +name: String
  for +args: Value.Json
  for +op: Openapi.Op
  for +path: String
  for e: {Openapi.find(ops, name) == Some{op} : Maybe<&2, Openapi.Op>}
  for c: {Openapi.check(op, args) == None{} : Maybe<&2, String>}
  for u: {Openapi.call(op, args) == Openapi.Unfilled{path} : Openapi.Call}
  {Openapi.plan(ops, name, args) == Openapi.Refused{Rpc.Err{Rpc.InvalidParams{},
    "No value for a parameter of " ++ path}} : Openapi.Plan}

# LAW: any other call is its operation's request
law plan_sends:
  for +ops: List<&2, Openapi.Op>
  for +name: String
  for +args: Value.Json
  for +op: Openapi.Op
  for +method: String
  for +target: String
  for +headers: List<&2, Http.Header>
  for +body: Maybe<&2, String>
  for e: {Openapi.find(ops, name) == Some{op} : Maybe<&2, Openapi.Op>}
  for c: {Openapi.check(op, args) == None{} : Maybe<&2, String>}
  for s: {Openapi.call(op, args) == Openapi.Send{method, target, headers, body}
    : Openapi.Call}
  {Openapi.plan(ops, name, args) == Openapi.Ask{method, target, headers,
    Maybe.default(&2, String, body, "")} : Openapi.Plan}

# LAW: a refused call sends nothing: it is its refusal, whatever `send` is
law run_refused:
  for out: Rpc.Out
  for send: String -> String -> List<&2, Http.Header> -> String -> IO(Http.Reply)
  {Openapi.run.on(Openapi.Refused{out}, send) == IO.pure(Rpc.Out, out)
    : IO(Rpc.Out)}

# LAW: a request is sent once, and its reply is what the call comes to
law run_asks:
  for method: String
  for target: String
  for headers: List<&2, Http.Header>
  for body: String
  for send: String -> String -> List<&2, Http.Header> -> String -> IO(Http.Reply)
  {Openapi.run.on(Openapi.Ask{method, target, headers, body}, send)
    == IO.bind(Http.Reply, Rpc.Out, send(method, target, headers, body),
      reply => IO.pure(Rpc.Out, Openapi.outcome(reply))) : IO(Rpc.Out)}

# LAW: a run does what is planned for the call
law run_plans:
  for ops: List<&2, Openapi.Op>
  for name: String
  for args: Value.Json
  for send: String -> String -> List<&2, Http.Header> -> String -> IO(Http.Reply)
  {Openapi.run(ops, name, args, send)
    == Openapi.run.on(Openapi.plan(ops, name, args), send) : IO(Rpc.Out)}
