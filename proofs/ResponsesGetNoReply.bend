# proofs of laws/ResponsesGetNoReply.bend
import Base
import ezjson@1.14.0.0/src/value.bend as Value
import ../src/rpc.bend as Rpc
import ../laws/ResponsesGetNoReply.bend as Laws

# with a valid id, exactly one of result and error makes a response
def valid(
  r: Bool,
  e: Bool,
  +id: Value.Json,
  one: {Rpc.one(r, e) == True{} : Bool}
) -> {Rpc.is.answer(True{}, True{}, id, r, e) == True{} : Bool}:
  match r e:
    case True{} True{}:
      one
    case True{} False{}:
      {==}
    case False{} True{}:
      {==}
    case False{} False{}:
      one

# what else makes an id fit does not matter when it is not there
def either(ok: Bool) -> {Bool.or(ok, True{}) == True{} : Bool}:
  match ok:
    case True{}:
      {==}
    case False{}:
      {==}

# no id is valid and not valid at once
def neither(has_id: Bool) -> {Bool.and(has_id, False{}) == False{} : Bool}:
  match has_id:
    case True{}:
      {==}
    case False{}:
      {==}

def Laws.response_is_answer(id, _params, r, e, one):
  f = Equal.sym(Bool, Rpc.is.answer(True{}, True{}, id, r, e), True{},
    valid(r, e, id, one))
  %f : {Bool.pick(Rpc.Msg, _, Rpc.Answer{id},
    Rpc.Junk{id, "Invalid Request: no method"}) == Rpc.Answer{id} : Rpc.Msg}
  {==}

def Laws.error_without_id(ok, id, _params):
  f = Equal.sym(Bool, Bool.or(ok, True{}), True{}, either(ok))
  %f : {Bool.pick(Rpc.Msg, _, Rpc.Answer{id}, Rpc.Junk{Rpc.head.id(False{}, ok,
    id), "Invalid Request: no method"}) == Rpc.Answer{id} : Rpc.Msg}
  {==}

def Laws.error_null_id(ok, _params):
  f = Equal.sym(Bool, Bool.or(ok, True{}), True{}, either(ok))
  %f : {Bool.pick(Rpc.Msg, _, Rpc.Answer{Value.JNull{}},
    Rpc.Junk{Rpc.head.id(True{}, ok, Value.JNull{}),
      "Invalid Request: no method"}) == Rpc.Answer{Value.JNull{}} : Rpc.Msg}
  {==}

def Laws.error_only(_err):
  {==}

def Laws.result_without_id(has_id, id, _params):
  f = Equal.sym(Bool, Bool.and(has_id, False{}), False{}, neither(has_id))
  %f : {Bool.pick(Rpc.Msg, _, Rpc.Answer{id}, Rpc.Junk{Bool.pick(Value.Json,
    _, id, Value.JNull{}), "Invalid Request: no method"})
    == Rpc.Junk{Value.JNull{}, "Invalid Request: no method"} : Rpc.Msg}
  {==}

def Laws.answer_is_quiet(_srv, _id):
  {==}
