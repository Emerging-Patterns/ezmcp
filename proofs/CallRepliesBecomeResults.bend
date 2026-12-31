# proofs of laws/CallRepliesBecomeResults.bend
import Base
import ezjson@1.15.0.0/main.bend as Json
import ezjson@1.15.0.0/src/value.bend as Value
import ../src/openapi.bend as Openapi
import ../src/rpc.bend as Rpc
import ../src/server.bend as Server
import ../laws/CallRepliesBecomeResults.bend as Laws

def Laws.outcome_torn(_why):
  {==}

def Laws.outcome_success(_status):
  {==}

def Laws.outcome_object(status, _headers, body, val, s, p, o):
  f = Equal.sym(Bool, Openapi.success(status), True{}, s)
  g = Equal.sym(Maybe<&2, Value.Json>, Json.parse(body), Some{val}, p)
  h = Equal.sym(Bool, Json.is_obj(val), True{}, o)
  %f : {Rpc.Ok{Openapi.outcome.body(_, body)}
    == Rpc.Ok{Server.structured(val, False{})} : Rpc.Out}
  %g : {Rpc.Ok{Openapi.outcome.read(body, _)}
    == Rpc.Ok{Server.structured(val, False{})} : Rpc.Out}
  %h : {Rpc.Ok{Openapi.outcome.json(body, _, val)}
    == Rpc.Ok{Server.structured(val, False{})} : Rpc.Out}
  {==}

def Laws.outcome_other(status, _headers, body, val, s, p, o):
  f = Equal.sym(Bool, Openapi.success(status), True{}, s)
  g = Equal.sym(Maybe<&2, Value.Json>, Json.parse(body), Some{val}, p)
  h = Equal.sym(Bool, Json.is_obj(val), False{}, o)
  %f : {Rpc.Ok{Openapi.outcome.body(_, body)}
    == Rpc.Ok{Server.result([Server.text(body)], False{})} : Rpc.Out}
  %g : {Rpc.Ok{Openapi.outcome.read(body, _)}
    == Rpc.Ok{Server.result([Server.text(body)], False{})} : Rpc.Out}
  %h : {Rpc.Ok{Openapi.outcome.json(body, _, val)}
    == Rpc.Ok{Server.result([Server.text(body)], False{})} : Rpc.Out}
  {==}

def Laws.outcome_text(status, _headers, body, s, p):
  f = Equal.sym(Bool, Openapi.success(status), True{}, s)
  g = Equal.sym(Maybe<&2, Value.Json>, Json.parse(body), None{}, p)
  %f : {Rpc.Ok{Openapi.outcome.body(_, body)}
    == Rpc.Ok{Server.result([Server.text(body)], False{})} : Rpc.Out}
  %g : {Rpc.Ok{Openapi.outcome.read(body, _)}
    == Rpc.Ok{Server.result([Server.text(body)], False{})} : Rpc.Out}
  {==}

def Laws.outcome_failed(status, _headers, body, s):
  f = Equal.sym(Bool, Openapi.success(status), False{}, s)
  %f : {Rpc.Ok{Openapi.outcome.body(_, body)}
    == Rpc.Ok{Server.result([Server.text(body)], True{})} : Rpc.Out}
  {==}
