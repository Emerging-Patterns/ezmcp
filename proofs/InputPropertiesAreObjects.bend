# proofs of laws/InputPropertiesAreObjects.bend
import Base
import ezjson@1.15.0.0/main.bend as Json
import ezjson@1.15.0.0/src/value.bend as Value
import ../src/openapi.bend as Openapi
import ../laws/InputPropertiesAreObjects.bend as Laws
import ./lemmas/BoolCharStringFacts.bend as M1

# a property's schema is an object
def property.obj(
  hit: Bool,
  val: Value.Json,
  e: {Json.is_obj(val) == hit : Bool}
) -> {Json.is_obj(Openapi.property.at(hit, val)) == True{} : Bool}:
  match hit:
    case True{}:
      e
    case False{}:
      {==}

# an object described is an object
def described.obj(
  +val: Value.Json,
  desc: Maybe<&2, String>,
  e: {Json.is_obj(val) == True{} : Bool}
) -> {Json.is_obj(Openapi.described(val, desc)) == True{} : Bool}:
  match desc:
    case None{}:
      e
    case Some{text}:
      f = Equal.sym(Bool, Json.is_obj(val), True{}, e)
      %f : {Json.is_obj(Openapi.described.at(_, val, text)) == True{} : Bool}
      {==}

# so a property's schema is one, described or not
def described.property(
  +val: Value.Json,
  desc: Maybe<&2, String>
) -> {Json.is_obj(Openapi.described(Openapi.property(val), desc)) == True{} : Bool}:
  described.obj(Openapi.property(val), desc, property.obj(Json.is_obj(val), val,
    {==}))

# two bits that are both True
def both(
  a: Bool,
  b: Bool,
  ea: {a == True{} : Bool},
  eb: {b == True{} : Bool}
) -> {Bool.and(a, b) == True{} : Bool}:
  match a:
    case False{}:
      M1.absurd(&2, {False{} == True{} : Bool}, ea)
    case True{}:
      eb

# the first of two bits that are True together
def left(
  a: Bool,
  b: Bool,
  e: {Bool.and(a, b) == True{} : Bool}
) -> {a == True{} : Bool}:
  match a:
    case False{}:
      M1.absurd(&2, {False{} == True{} : Bool}, e)
    case True{}:
      {==}

# and the second
def right(
  a: Bool,
  b: Bool,
  e: {Bool.and(a, b) == True{} : Bool}
) -> {b == True{} : Bool}:
  match a:
    case False{}:
      M1.absurd(&2, {b == True{} : Bool}, e)
    case True{}:
      e

# an object put in the place of a member, or after it
def put.at.objects(
  hit: Bool,
  +k2: String,
  +v2: Value.Json,
  +rest: List<&2, Openapi.Mem()>,
  +key: String,
  +val: Value.Json,
  ev: {Json.is_obj(val) == True{} : Bool},
  +e: {Bool.and(Json.is_obj(v2), Laws.objects(rest)) == True{} : Bool},
  more: {Laws.objects(Openapi.put(rest, key, val)) == True{} : Bool}
) -> {Laws.objects(Openapi.put.at(hit, k2, v2, rest, key, val, _u => Openapi.put(rest, key, val))) == True{} : Bool}:
  match hit:
    case True{}:
      both(Json.is_obj(val), Laws.objects(rest), ev, right(Json.is_obj(v2),
        Laws.objects(rest), e))
    case False{}:
      both(Json.is_obj(v2), Laws.objects(Openapi.put(rest, key, val)),
        left(Json.is_obj(v2), Laws.objects(rest), e), more)

# an object put among objects leaves objects
def put.objects(
  props: List<&2, Openapi.Mem()>,
  +key: String,
  +val: Value.Json,
  +ev: {Json.is_obj(val) == True{} : Bool},
  +e: {Laws.objects(props) == True{} : Bool}
) -> {Laws.objects(Openapi.put(props, key, val)) == True{} : Bool}:
  match props:
    case []:
      both(Json.is_obj(val), True{}, ev, {==})
    case (+k2, +v2) <> +rest:
      put.at.objects(String.eq(k2, key), k2, v2, rest, key, val, ev, e,
        put.objects(rest, key, val, ev, right(Json.is_obj(v2),
        Laws.objects(rest), e)))

# a parameter added to objects leaves objects
def param.objects(
  name: Maybe<&2, String>,
  ok: Bool,
  +one: Value.Json,
  st: Openapi.In,
  e: {Laws.objects(Laws.properties(st)) == True{} : Bool}
) -> {Laws.objects(Laws.properties(Openapi.input.param.of(name, ok, one, st))) == True{} : Bool}:
  match name ok st:
    case Some{+got} True{} Openapi.In{props, req}:
      put.objects(props, got, Openapi.described(Openapi.property(
        Openapi.schema(Json.get(one, "schema"))), Openapi.full(Json.as_str(
        Json.get(one, "description")))), described.property(Openapi.schema(
        Json.get(one, "schema")), Openapi.full(Json.as_str(Json.get(one,
        "description")))), e)
    case Some{_got} False{} Openapi.In{props, req}:
      e
    case None{} _ok Openapi.In{props, req}:
      e

# so do any number of them
def params.objects(
  ps: List<&2, Value.Json>,
  +st: Openapi.In,
  e: {Laws.objects(Laws.properties(st)) == True{} : Bool}
) -> {Laws.objects(Laws.properties(Openapi.input.params(ps, st))) == True{} : Bool}:
  match ps:
    case []:
      e
    case +one <> rest:
      params.objects(rest, Openapi.input.param(one, st), param.objects(
        Openapi.full(Json.as_str(Json.get(one, "name"))), Openapi.schema.ok(
        Json.get(one, "schema")), one, st, e))

# a body's schema is an object, JSON or text
def body.obj(
  json: Bool,
  +rb: Value.Json,
  +mt: String
) -> {Json.is_obj(Openapi.body.schema(json, rb, mt)) == True{} : Bool}:
  match json:
    case True{}:
      +sc = Openapi.schema(Json.get(Json.get(Json.get(rb, "content"),
        "application/json"), "schema"))
      described.property(sc, Openapi.first(Openapi.full(Json.as_str(Json.get(rb,
        "description"))), Openapi.first(Openapi.full(Json.as_str(Json.get(
        Openapi.property(sc), "description"))), Some{"The JSON request body."})))
    case False{}:
      {==}

# and a body added to objects leaves objects
def body.objects(
  none: Bool,
  +rb: Value.Json,
  +mt: String,
  st: Openapi.In,
  e: {Laws.objects(Laws.properties(st)) == True{} : Bool}
) -> {Laws.objects(Laws.properties(Openapi.input.body.at(none, rb, mt, st))) == True{} : Bool}:
  match none st:
    case True{} Openapi.In{props, req}:
      e
    case False{} Openapi.In{props, req}:
      put.objects(props, "requestBody", Openapi.body.schema(String.eq(mt,
        "application/json"), rb, mt), body.obj(String.eq(mt,
        "application/json"), rb, mt), e)

def Laws.oas_properties(ps, rb, mt):
  body.objects(String.is_empty(mt), rb, mt, Openapi.input.params(ps,
    Openapi.In{[], []}), params.objects(ps, Openapi.In{[], []}, {==}))

def Laws.oas_property_object(val, e):
  f = Equal.sym(Bool, Json.is_obj(val), True{}, e)
  %f : {Openapi.property.at(_, val) == val : Value.Json}
  {==}

def Laws.oas_property_any(val, e):
  f = Equal.sym(Bool, Json.is_obj(val), False{}, e)
  %f : {Openapi.property.at(_, val) == Openapi.object([]) : Value.Json}
  {==}
