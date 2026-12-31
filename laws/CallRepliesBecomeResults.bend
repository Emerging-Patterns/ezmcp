# `server/tools#error-handling`: "Tool Execution Errors: Reported in tool
# results with `isError: true`"; "Protocol Errors: ... Server errors".
# `openapi.run` turns the API's reply into the call's answer. A status from
# 200 to 299 is a successful tool result: of a body that is a JSON object,
# the result with that structured content
# (laws/StructuredResultsCarryText.bend), of any other body one text block
# holding it. Any other status is a failed tool result (`isError` true) of one
# text block holding the body, so that the model reads why. A reply that did
# not arrive whole is a -32603 error saying why
import Base
import ezhttp@0.61.0.0/src/http.bend as Http
import ezjson@1.14.0.0/main.bend as Json
import ezjson@1.14.0.0/src/value.bend as Value
import ../src/openapi.bend as Openapi
import ../src/rpc.bend as Rpc
import ../src/server.bend as Server

# LAW: a torn reply is an internal error
law outcome_torn:
  for why: String
  {Openapi.outcome(Http.Torn{why}) == Rpc.Err{Rpc.InternalError{}, why}
    : Rpc.Out}

# LAW: a success is a status from 200 to 299
law outcome_success:
  for +status: U32
  {Openapi.success(status)
    == Bool.and(U32.is_le(200, status), U32.is_lt(status, 300)) : Bool}

# LAW: a success with a JSON object is that object, structured
law outcome_object:
  for +status: U32
  for headers: List<&2, Http.Header>
  for +body: String
  for +val: Value.Json
  for s: {Openapi.success(status) == True{} : Bool}
  for p: {Json.parse(body) == Some{val} : Maybe<&2, Value.Json>}
  for o: {Json.is_obj(val) == True{} : Bool}
  {Openapi.outcome(Http.Reply{status, headers, body})
    == Rpc.Ok{Server.structured(val, False{})} : Rpc.Out}

# LAW: a success with other JSON is its text
law outcome_other:
  for +status: U32
  for headers: List<&2, Http.Header>
  for +body: String
  for +val: Value.Json
  for s: {Openapi.success(status) == True{} : Bool}
  for p: {Json.parse(body) == Some{val} : Maybe<&2, Value.Json>}
  for o: {Json.is_obj(val) == False{} : Bool}
  {Openapi.outcome(Http.Reply{status, headers, body})
    == Rpc.Ok{Server.result([Server.text(body)], False{})} : Rpc.Out}

# LAW: a success with no JSON is its text
law outcome_text:
  for +status: U32
  for headers: List<&2, Http.Header>
  for +body: String
  for s: {Openapi.success(status) == True{} : Bool}
  for p: {Json.parse(body) == None{} : Maybe<&2, Value.Json>}
  {Openapi.outcome(Http.Reply{status, headers, body})
    == Rpc.Ok{Server.result([Server.text(body)], False{})} : Rpc.Out}

# LAW: any other status is a failed result of the body's text
law outcome_failed:
  for +status: U32
  for headers: List<&2, Http.Header>
  for +body: String
  for s: {Openapi.success(status) == False{} : Bool}
  {Openapi.outcome(Http.Reply{status, headers, body})
    == Rpc.Ok{Server.result([Server.text(body)], True{})} : Rpc.Out}
