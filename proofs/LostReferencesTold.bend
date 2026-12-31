# proofs of laws/LostReferencesTold.bend
import Base
import ezjson@1.15.0.0/main.bend as Json
import ezjson@1.15.0.0/src/value.bend as Value
import ../src/openapi.bend as Openapi
import ../laws/LostReferencesTold.bend as Laws

def Laws.oas_lost_told(_doc, _path, _method, _ips, _oper):
  {==}

def Laws.oas_noted_none(_text):
  {==}

def Laws.oas_noted_some(_text, _one, _rest):
  {==}

def Laws.oas_parameters(_doc, _holder):
  {==}

def Laws.oas_kept_found(raw, got, raws, gots, e):
  f = Equal.sym(Bool, Openapi.has_name(got), True{}, e)
  %f : {Openapi.kept.at(_, raw, got) <> Openapi.kept(raws, gots)
    == got <> Openapi.kept(raws, gots) : List<&2, Value.Json>}
  {==}

def Laws.oas_kept_lost(raw, got, raws, gots, e):
  f = Equal.sym(Bool, Openapi.has_name(got), False{}, e)
  %f : {Openapi.kept.at(_, raw, got) <> Openapi.kept(raws, gots)
    == raw <> Openapi.kept(raws, gots) : List<&2, Value.Json>}
  {==}

def Laws.oas_lost_ref(one, rest, ref, en, er):
  fn = Equal.sym(Bool, Openapi.has_name(one), False{}, en)
  fr = Equal.sym(Maybe<&2, String>, Json.as_str(Json.get(one, "$ref")),
    Some{ref}, er)
  %fn : {List.append(&2, String, Openapi.lost.one(_, Json.as_str(Json.get(one,
    "$ref"))), Openapi.lost(rest)) == ref <> Openapi.lost(rest)
    : List<&2, String>}
  %fr : {List.append(&2, String, Openapi.lost.one(False{}, _),
    Openapi.lost(rest)) == ref <> Openapi.lost(rest) : List<&2, String>}
  {==}

# a parameter that has a name loses no reference
def lost.none(
  ref: Maybe<&2, String>
) -> {Openapi.lost.one(True{}, ref) == [] : List<&2, String>}:
  match ref:
    case None{}:
      {==}
    case Some{_got}:
      {==}

def Laws.oas_lost_named(one, rest, e):
  fn = Equal.sym(Bool, Openapi.has_name(one), True{}, e)
  fl = Equal.sym(List<&2, String>, Openapi.lost.one(True{}, Json.as_str(
    Json.get(one, "$ref"))), [], lost.none(Json.as_str(Json.get(one,
    "$ref"))))
  %fn : {List.append(&2, String, Openapi.lost.one(_, Json.as_str(Json.get(one,
    "$ref"))), Openapi.lost(rest)) == Openapi.lost(rest) : List<&2, String>}
  %fl : {List.append(&2, String, _, Openapi.lost(rest)) == Openapi.lost(rest)
    : List<&2, String>}
  {==}

def Laws.oas_lost_body(raw, rb, ref, ec, er):
  fc = Equal.sym(Bool, Json.is_obj(Json.get(rb, "content")), False{}, ec)
  fr = Equal.sym(Maybe<&2, String>, Json.as_str(Json.get(raw, "$ref")),
    Some{ref}, er)
  %fc : {Openapi.lost.one(_, Json.as_str(Json.get(raw, "$ref"))) == [ref]
    : List<&2, String>}
  %fr : {Openapi.lost.one(False{}, _) == [ref] : List<&2, String>}
  {==}

def Laws.oas_lost_body_found(raw, rb, e):
  f = Equal.sym(Bool, Json.is_obj(Json.get(rb, "content")), True{}, e)
  %f : {Openapi.lost.one(_, Json.as_str(Json.get(raw, "$ref"))) == []
    : List<&2, String>}
  lost.none(Json.as_str(Json.get(raw, "$ref")))
