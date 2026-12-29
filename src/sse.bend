# ezmcp/src/sse: the events of a text/event-stream body, as an MCP client
# reads a POST's reply when the server streams it
# (basic/transports#sending-messages-to-the-server). What a line, a field
# and an event are is WHATWG HTML's (`#event-stream-interpretation`). Of an
# event's fields `data` and `event` are read; `id`, `retry` and comments are
# not.
import Base

# while reading: the current event's data so far (if it has any) and its
# type, and the data of the messages that ended, the latest first
type Sse is Data:
  Sse{cur: Maybe<&2, String>, kind: String, past: List<&2, String>}

def ends.at(cr: Bool, lf: Bool, ch: Char, rest: Bool -> String) -> String:
  match cr lf:
    case True{} _lf:
      SCon{'\n', rest(True{})}
    case False{} True{}:
      rest(False{})
    case False{} False{}:
      SCon{ch, rest(False{})}

# a text with each line end, `\r\n`, `\n` or `\r`, as `\n`; `after` when the
# char before it is a `\r`
def ends(text: String, after: Bool) -> String:
  match text:
    case SNil{}:
      SNil{}
    case SCon{+ch, +rest}:
      ends.at(Char.is_eq(ch, '\r'), Bool.and(after, Char.is_eq(ch, '\n')), ch,
        cr => ends(rest, cr))

# a text less one byte order mark at its start
def unmarked(text: String) -> String:
  match text:
    case SNil{}:
      SNil{}
    case SCon{Chr{+cp}, +rest}:
      Bool.pick(String, U32.is_eq(cp, 65279), rest, SCon{Chr{cp}, rest})

# a field's value: the text after its colon, less one space
def value(text: String) -> String:
  match text:
    case SNil{}:
      SNil{}
    case SCon{+h, +t}:
      Bool.pick(String, Char.is_eq(h, ' '), t, SCon{h, t})

# more data for the current event
def more(cur: Maybe<&2, String>, val: String) -> Maybe<&2, String>:
  match cur:
    case None{}:
      Some{val}
    case Some{d}:
      Some{d ++ "\n" ++ val}

# whether an event of this type is a message: one with none is
def message(+kind: String) -> Bool:
  Bool.or(String.is_empty(kind), String.eq(kind, "message"))

def end.at(
  message: Bool,
  cur: Maybe<&2, String>,
  past: List<&2, String>
) -> List<&2, String>:
  match message cur:
    case True{} Some{d}:
      d <> past
    case _message _cur:
      past

# the messages after an event ends: its data, if it is one and has any
def end(
  cur: Maybe<&2, String>,
  +kind: String,
  past: List<&2, String>
) -> List<&2, String>:
  end.at(message(kind), cur, past)

def field.at(bare: Bool, named: Bool, +line: String, name: String) -> Maybe<&2, String>:
  match bare named:
    case True{} _named:
      Some{""}
    case False{} True{}:
      Some{value(String.drop(line, 1n+String.length(name)))}
    case False{} False{}:
      None{}

# a line's value for the field of a name, when it is a line of that field:
# the name alone, or the name and a colon
def field(+line: String, +name: String) -> Maybe<&2, String>:
  field.at(String.eq(line, name), String.starts_with(line, name ++ ":"), line,
    name)

def line.kind(got: Maybe<&2, String>, text: Sse) -> Sse:
  match got text:
    case None{} Sse{cur, kind, past}:
      Sse{cur, kind, past}
    case Some{val} Sse{cur, _kind, past}:
      Sse{cur, val, past}

def line.data(got: Maybe<&2, String>, +line: String, text: Sse) -> Sse:
  match got text:
    case Some{val} Sse{cur, kind, past}:
      Sse{more(cur, val), kind, past}
    case None{} Sse{cur, kind, past}:
      line.kind(field(line, "event"), Sse{cur, kind, past})

def line.of(blank: Bool, +line: String, text: Sse) -> Sse:
  match blank text:
    case True{} Sse{cur, kind, past}:
      Sse{None{}, "", end(cur, kind, past)}
    case False{} Sse{cur, kind, past}:
      line.data(field(line, "data"), line, Sse{cur, kind, past})

# one line of the stream: a blank one ends the event, a `data` one adds to
# its data, an `event` one is its type
def line(text: Sse, +line2: String) -> Sse:
  line.of(String.is_empty(line2), line2, text)

# every line of the stream, in order
def lines(ls: List<&2, String>, text: Sse) -> Sse:
  match ls:
    case []:
      text
    case l <> rest:
      lines(rest, line(text, l))

# the messages of a stream that has ended, in order, an unfinished one last
def fin(text: Sse) -> List<&2, String>:
  match text:
    case Sse{cur, kind, past}:
      List.reverse(&2, String, end(cur, kind, past))

# the data of each message of a stream, in order; one the stream cut off
# before its blank line still counts
def messages(body: String) -> List<&2, String>:
  fin(lines(String.lines(ends(unmarked(body), False{})), Sse{None{}, "", []}))
