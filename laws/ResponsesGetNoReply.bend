# `basic#responses`, JSON-RPC §5: a response holds an id and "Either a
# `result` or an `error` **MUST** be set." In an error the id "**MUST** be
# Null" when it could not be read in the request, and MCP's
# `JSONRPCErrorResponse` (2025-11-25 `schema.json`) may leave it out. An
# object with jsonrpc `"2.0"`, no method and exactly one of `result` and
# `error` is a response when its id is valid, and one with an `error` also
# when its id is null or missing; a server's act on a response is to send
# nothing (ezmcp sends no requests, so it awaits none), and so an error is
# never answered with another
import Base
import ezjson@1.10.0.0/main.bend as Json
import ezjson@1.10.0.0/src/value.bend as Value
import ../src/rpc.bend as Rpc
import ../src/server.bend as Server

# LAW: a message with no method, a valid id and exactly one of result and
# error is a response
law response_is_answer:
  for id: Value.Json
  for params: Value.Json
  for r: Bool
  for e: Bool
  for one: {Rpc.one(r, e) == True{} : Bool}
  {Rpc.decide(Rpc.Head{True{}, True{}, True{}, True{}, id, None{}, params, r,
    e}) == Rpc.Answer{id} : Rpc.Msg}

# LAW: an error with no id is a response, whatever `id` reads as
law error_without_id:
  for ok: Bool
  for id: Value.Json
  for params: Value.Json
  {Rpc.decide(Rpc.Head{True{}, True{}, False{}, ok, id, None{}, params,
    False{}, True{}}) == Rpc.Answer{id} : Rpc.Msg}

# LAW: and so is one with a null id
law error_null_id:
  for ok: Bool
  for params: Value.Json
  {Rpc.decide(Rpc.Head{True{}, True{}, True{}, ok, Value.JNull{}, None{},
    params, False{}, True{}}) == Rpc.Answer{Value.JNull{}} : Rpc.Msg}

# LAW: the message `{"jsonrpc": "2.0", "error": err}` is one, for every error
law error_only:
  for err: Value.Json
  {Rpc.classify(Json.obj([("jsonrpc", Json.str("2.0")), ("error", err)]))
    == Rpc.Answer{Value.JNull{}} : Rpc.Msg}

# LAW: a result with no valid id is not
law result_without_id:
  for has_id: Bool
  for id: Value.Json
  for params: Value.Json
  {Rpc.decide(Rpc.Head{True{}, True{}, has_id, False{}, id, None{}, params,
    True{}, False{}}) == Rpc.Junk{Json.null(), "Invalid Request: no method"}
    : Rpc.Msg}

# LAW: a response gets nothing back
law answer_is_quiet:
  for srv: Server.Server
  for id: Value.Json
  {Server.handle(srv, Rpc.Answer{id}) == Server.Quiet{} : Server.Act}
