# proofs of laws/ClientReadsJsonOrStream.bend
import Base
import ezjson@1.14.0.0/src/value.bend as Value
import ../src/rpc.bend as Rpc
import ../src/sse.bend as Sse
import ../src/client.bend as Client
import ../laws/ClientReadsJsonOrStream.bend as Laws

# a char that ends no line is as it is, whatever is before it
def no.end(
  after: Bool,
  +ch: Char,
  +rest: String
) -> {Sse.ends.at(False{}, Bool.and(after, False{}), ch,
  cr => Sse.ends(rest, cr)) == SCon{ch, Sse.ends(rest, False{})} : String}:
  match after:
    case True{}:
      {==}
    case False{}:
      {==}

# an event with no data adds no message, whatever its type
def bare(
  message: Bool,
  past: List<&2, String>
) -> {Sse.end.at(message, None{}, past) == past : List<&2, String>}:
  match message:
    case True{}:
      {==}
    case False{}:
      {==}

def Laws.took_ok(_ctype, _text, _status):
  {==}

def Laws.body_sse(_text):
  {==}

def Laws.body_json(_text):
  {==}

def Laws.stream_got(one, rest, last, id, result, e):
  f = Equal.sym(Rpc.Reply, Rpc.read(one), Rpc.Got{id, result}, e)
  %f : {Client.first.at(_, why => Client.first(rest, why)) == Rpc.Got{id,
    result} : Rpc.Reply}
  {==}

def Laws.stream_refused(one, rest, last, id, code, text, e):
  f = Equal.sym(Rpc.Reply, Rpc.read(one), Rpc.Refused{id, code, text}, e)
  %f : {Client.first.at(_, why => Client.first(rest, why))
    == Rpc.Refused{id, code, text} : Rpc.Reply}
  {==}

def Laws.stream_passed(one, rest, last, why, e):
  f = Equal.sym(Rpc.Reply, Rpc.read(one), Rpc.Unread{why}, e)
  %f : {Client.first.at(_, got => Client.first(rest, got))
    == Client.first(rest, Rpc.Unread{why}) : Rpc.Reply}
  {==}

def Laws.stream_over(_last):
  {==}

def Laws.sse_messages(_body):
  {==}

def Laws.sse_mark(_rest):
  {==}

def Laws.sse_no_mark(cp, rest, e):
  f = Equal.sym(Bool, U32.is_eq(cp, 65279), False{}, e)
  %f : {Bool.pick(String, _, rest, SCon{Chr{cp}, rest}) == SCon{Chr{cp}, rest}
    : String}
  {==}

def Laws.sse_ends_cr(_rest, _after):
  {==}

def Laws.sse_ends_crlf(_rest):
  {==}

def Laws.sse_ends_lf(_rest):
  {==}

def Laws.sse_ends_other(ch, rest, after, ec, el):
  fc = Equal.sym(Bool, Char.is_eq(ch, '\r'), False{}, ec)
  fl = Equal.sym(Bool, Char.is_eq(ch, '\n'), False{}, el)
  %fc : {Sse.ends.at(_, Bool.and(after, Char.is_eq(ch, '\n')), ch,
    cr => Sse.ends(rest, cr)) == SCon{ch, Sse.ends(rest, False{})} : String}
  %fl : {Sse.ends.at(False{}, Bool.and(after, _), ch,
    cr => Sse.ends(rest, cr)) == SCon{ch, Sse.ends(rest, False{})} : String}
  no.end(after, ch, rest)

def Laws.sse_lines(_l, _rest, _text):
  {==}

def Laws.sse_data(_cur, _kind, _past, _x):
  {==}

def Laws.sse_data_bare(_cur, _kind, _past):
  {==}

def Laws.sse_event(_cur, _kind, _past, _x):
  {==}

def Laws.sse_other(cur, kind, past, line, eb, ed, ee):
  fb = Equal.sym(Bool, String.is_empty(line), False{}, eb)
  fd = Equal.sym(Maybe<&2, String>, Sse.field(line, "data"), None{}, ed)
  fe = Equal.sym(Maybe<&2, String>, Sse.field(line, "event"), None{}, ee)
  %fb : {Sse.line.of(_, line, Sse.Sse{cur, kind, past}) == Sse.Sse{cur, kind,
    past} : Sse.Sse}
  %fd : {Sse.line.data(_, line, Sse.Sse{cur, kind, past}) == Sse.Sse{cur, kind,
    past} : Sse.Sse}
  %fe : {Sse.line.kind(_, Sse.Sse{cur, kind, past}) == Sse.Sse{cur, kind, past}
    : Sse.Sse}
  {==}

def Laws.sse_field_none(line, name, e, s):
  fe = Equal.sym(Bool, String.eq(line, name), False{}, e)
  fs = Equal.sym(Bool, String.starts_with(line, name ++ ":"), False{}, s)
  %fe : {Sse.field.at(_, String.starts_with(line, name ++ ":"), line, name)
    == None{} : Maybe<&2, String>}
  %fs : {Sse.field.at(False{}, _, line, name) == None{} : Maybe<&2, String>}
  {==}

def Laws.sse_end(_cur, _kind, _past):
  {==}

def Laws.sse_fin(_cur, _kind, _past):
  {==}

def Laws.sse_end_message(d, kind, past, e):
  f = Equal.sym(Bool, Sse.message(kind), True{}, e)
  %f : {Sse.end.at(_, Some{d}, past) == d <> past : List<&2, String>}
  {==}

def Laws.sse_end_other(cur, kind, past, e):
  f = Equal.sym(Bool, Sse.message(kind), False{}, e)
  %f : {Sse.end.at(_, cur, past) == past : List<&2, String>}
  {==}

def Laws.sse_end_bare(kind, past):
  bare(Sse.message(kind), past)

def Laws.sse_message(_kind):
  {==}

def Laws.sse_more(_d, _x):
  {==}
