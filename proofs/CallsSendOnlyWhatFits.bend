# proofs of laws/CallsSendOnlyWhatFits.bend
import Base
import ezhttp@0.59.0.0/src/http.bend as Http
import ../src/openapi.bend as Openapi
import ../src/rpc.bend as Rpc
import ../laws/CallsSendOnlyWhatFits.bend as Laws

def Laws.find_none(_name):
  {==}

def Laws.find_hit(op, rest, name, e):
  f = Equal.sym(Bool, String.eq(Openapi.name(op), name), True{}, e)
  %f : {Openapi.find.at(_, op, Openapi.find(rest, name)) == Some{op}
    : Maybe<&2, Openapi.Op>}
  {==}

def Laws.find_miss(op, rest, name, e):
  f = Equal.sym(Bool, String.eq(Openapi.name(op), name), False{}, e)
  %f : {Openapi.find.at(_, op, Openapi.find(rest, name))
    == Openapi.find(rest, name) : Maybe<&2, Openapi.Op>}
  {==}

def Laws.plan_unknown(ops, name, args, e):
  f = Equal.sym(Maybe<&2, Openapi.Op>, Openapi.find(ops, name), None{}, e)
  %f : {Openapi.plan.found(name, args, _) == Openapi.plan.refused(
    "Unknown tool: " ++ name) : Openapi.Plan}
  {==}

def Laws.plan_misfit(ops, name, args, op, why, e, c):
  f = Equal.sym(Maybe<&2, Openapi.Op>, Openapi.find(ops, name), Some{op}, e)
  g = Equal.sym(Maybe<&2, String>, Openapi.check(op, args), Some{why}, c)
  %f : {Openapi.plan.found(name, args, _) == Openapi.plan.refused(why)
    : Openapi.Plan}
  %g : {Openapi.plan.checked(op, args, _) == Openapi.plan.refused(why)
    : Openapi.Plan}
  {==}

def Laws.plan_unfilled(ops, name, args, op, path, e, c, u):
  f = Equal.sym(Maybe<&2, Openapi.Op>, Openapi.find(ops, name), Some{op}, e)
  g = Equal.sym(Maybe<&2, String>, Openapi.check(op, args), None{}, c)
  h = Equal.sym(Openapi.Call, Openapi.call(op, args), Openapi.Unfilled{path}, u)
  %f : {Openapi.plan.found(name, args, _) == Openapi.plan.refused(
    "No value for a parameter of " ++ path) : Openapi.Plan}
  %g : {Openapi.plan.checked(op, args, _) == Openapi.plan.refused(
    "No value for a parameter of " ++ path) : Openapi.Plan}
  %h : {Openapi.plan.send(_) == Openapi.plan.refused(
    "No value for a parameter of " ++ path) : Openapi.Plan}
  {==}

def Laws.plan_sends(ops, name, args, op, method, target, headers, body, e, c, s):
  f = Equal.sym(Maybe<&2, Openapi.Op>, Openapi.find(ops, name), Some{op}, e)
  g = Equal.sym(Maybe<&2, String>, Openapi.check(op, args), None{}, c)
  h = Equal.sym(Openapi.Call, Openapi.call(op, args),
    Openapi.Send{method, target, headers, body}, s)
  %f : {Openapi.plan.found(name, args, _) == Openapi.Ask{method, target,
    headers, Maybe.default(&2, String, body, "")} : Openapi.Plan}
  %g : {Openapi.plan.checked(op, args, _) == Openapi.Ask{method, target,
    headers, Maybe.default(&2, String, body, "")} : Openapi.Plan}
  %h : {Openapi.plan.send(_) == Openapi.Ask{method, target, headers,
    Maybe.default(&2, String, body, "")} : Openapi.Plan}
  {==}

def Laws.run_refused(_out, _send):
  {==}

def Laws.run_asks(_method, _target, _headers, _body, _send):
  {==}

def Laws.run_plans(_ops, _name, _args, _send):
  {==}
