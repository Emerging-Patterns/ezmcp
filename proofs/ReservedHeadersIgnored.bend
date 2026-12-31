# proofs of laws/ReservedHeadersIgnored.bend
import Base
import ezjson@1.15.0.0/main.bend as Json
import ezjson@1.15.0.0/src/value.bend as Value
import ../src/openapi.bend as Openapi
import ../laws/ReservedHeadersIgnored.bend as Laws

def Laws.oas_reserved(_name):
  {==}

def Laws.oas_usable_skip(one, rest, e):
  f = Equal.sym(Bool, Openapi.ignored(one), True{}, e)
  %f : {Openapi.usable.at(_, one, Openapi.usable(rest)) == Openapi.usable(rest)
    : List<&2, Value.Json>}
  {==}

def Laws.oas_usable_keep(one, rest, e):
  f = Equal.sym(Bool, Openapi.ignored(one), False{}, e)
  %f : {Openapi.usable.at(_, one, Openapi.usable(rest))
    == one <> Openapi.usable(rest) : List<&2, Value.Json>}
  {==}

def Laws.oas_ignored_header(one, e):
  f = Equal.sym(Bool, String.eq(Openapi.str.at(one, "in"), "header"), False{},
    e)
  %f : {Bool.and(_, Openapi.reserved(Openapi.str.at(one, "name"))) == False{}
    : Bool}
  {==}

def Laws.oas_op_usable(doc, path, method, ips, oper, ps, rb, mt, ep, eb, em):
  %em : {Laws.input(Openapi.op(doc, path, method, ips, oper))
    == (Openapi.input.of(Openapi.input.body(rb, _, Openapi.input.params(ps,
      Openapi.In{[], []}))), Openapi.params.of(ps))
    : Value.Json & List<&2, Openapi.Param>}
  %eb : {Laws.input(Openapi.op(doc, path, method, ips, oper))
    == (Openapi.input.of(Openapi.input.body(_, Openapi.media.of(_,
      Json.is_obj(_)), Openapi.input.params(ps, Openapi.In{[], []}))),
      Openapi.params.of(ps)) : Value.Json & List<&2, Openapi.Param>}
  %ep : {Laws.input(Openapi.op(doc, path, method, ips, oper))
    == (Openapi.input.of(Openapi.input.body(Openapi.dereferenced(doc,
      Json.get(oper, "requestBody")), Openapi.media.of(Openapi.dereferenced(doc,
      Json.get(oper, "requestBody")), Json.is_obj(Openapi.dereferenced(doc,
      Json.get(oper, "requestBody")))), Openapi.input.params(_, Openapi.In{[],
      []}))), Openapi.params.of(_)) : Value.Json & List<&2, Openapi.Param>}
  {==}

# a parameter's place, by what its `in` is, is clear when it is none to
# ignore
def place.clear(
  path: Bool,
  query: Bool,
  header: Bool,
  cookie: Bool,
  name: String,
  rest: List<&2, Openapi.Param>,
  bad: Bool,
  eb: {Openapi.reserved(name) == bad : Bool},
  e: {Bool.and(header, bad) == False{} : Bool},
  er: {Laws.clear(rest) == True{} : Bool}
) -> {Laws.clear(Openapi.Param{name, Bool.pick(Openapi.Place, path,
  Openapi.InPath{}, Bool.pick(Openapi.Place, query, Openapi.InQuery{},
  Bool.pick(Openapi.Place, header, Openapi.InHeader{}, Bool.pick(Openapi.Place,
  cookie, Openapi.InCookie{}, Openapi.InNone{}))))} <> rest) == True{} : Bool}:
  match path query header cookie:
    case True{} _q _h _c:
      er
    case False{} True{} _h _c:
      er
    case False{} False{} False{} True{}:
      er
    case False{} False{} False{} False{}:
      er
    case False{} False{} True{} _c:
      %Equal.sym(Bool, Openapi.reserved(name), False{}, Equal.trans(Bool,
        Openapi.reserved(name), bad, False{}, eb, e)) : {Bool.and(Bool.not(_),
        Laws.clear(rest)) == True{} : Bool}
      er

# so is a parameter made of a name that is there and not empty
def named.clear(
  empty: Bool,
  +name: String,
  +loc: String,
  rest: List<&2, Openapi.Param>,
  e: {Bool.and(String.eq(loc, "header"), Openapi.reserved(name)) == False{} : Bool},
  er: {Laws.clear(rest) == True{} : Bool}
) -> {Laws.clear(List.append(&2, Openapi.Param, Openapi.param.of(Bool.pick(
  Maybe<&2, String>, empty, None{}, Some{name}), loc), rest)) == True{} : Bool}:
  match empty:
    case True{}:
      er
    case False{}:
      place.clear(String.eq(loc, "path"), String.eq(loc, "query"),
        String.eq(loc, "header"), String.eq(loc, "cookie"), name, rest,
        Openapi.reserved(name), {==}, e, er)

# and one made of any name
def param.clear(
  text: Maybe<&2, String>,
  +loc: String,
  rest: List<&2, Openapi.Param>,
  e: {Bool.and(String.eq(loc, "header"), Openapi.reserved(Maybe.default(&2, String, text, ""))) == False{} : Bool},
  er: {Laws.clear(rest) == True{} : Bool}
) -> {Laws.clear(List.append(&2, Openapi.Param, Openapi.param.of(Openapi.full(text), loc), rest)) == True{} : Bool}:
  match text:
    case None{}:
      er
    case Some{+name}:
      named.clear(String.is_empty(name), name, loc, rest, e, er)

# a parameter kept or left out leaves the rest as clear as they were
def usable.clear(
  skip: Bool,
  +one: Value.Json,
  +rest: List<&2, Value.Json>,
  e: {Openapi.ignored(one) == skip : Bool},
  er: {Laws.clear(Openapi.params.of(rest)) == True{} : Bool}
) -> {Laws.clear(Openapi.params.of(Openapi.usable.at(skip, one, rest))) == True{} : Bool}:
  match skip:
    case True{}:
      er
    case False{}:
      param.clear(Json.as_str(Json.get(one, "name")), Openapi.str.at(one, "in"),
        Openapi.params.of(rest), e, er)

def Laws.oas_reserved_clear(ps):
  match ps:
    case []:
      {==}
    case +one <> +rest:
      usable.clear(Openapi.ignored(one), one, Openapi.usable(rest), {==},
        Laws.oas_reserved_clear(rest))
