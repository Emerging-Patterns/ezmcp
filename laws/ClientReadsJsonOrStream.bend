# `basic/transports#sending-messages-to-the-server`: the server returns an
# event stream or one JSON object; "The client **MUST** support both these
# cases", and in a stream the server "**MAY** send JSON-RPC _requests_ and
# _notifications_ before sending the JSON-RPC _response_". A 200 reply whose
# `Content-Type` is `text/event-stream` is read as the first of its messages
# that is a response (laws/ClientReadsReplies.bend says which are), whatever
# comes before or after it; with none, it is unread, with why the last message
# is no response. Any other 200 reply is read from its body. The messages of a
# stream are WHATWG HTML's (`#parsing-an-event-stream`,
# `#event-stream-interpretation`): one byte order mark at the start is
# dropped; a line ends at `\r\n`, `\n` or `\r`; a `data` line adds its value,
# less one leading space, to the current event, whose data lines are joined by
# newlines; an `event` line is its type; a line with no colon is a field with
# no value; any other line changes nothing; a blank line ends the event. An
# event with data is a message when its type is `message` or none is given.
# ezmcp also reads the event a stream was cut off in
#
# also rests on: laws/ClientReadsReplies.bend
import Base
import ezjson@1.10.0.0/src/value.bend as Value
import ../src/rpc.bend as Rpc
import ../src/sse.bend as Sse
import ../src/client.bend as Client

# LAW: a 200 reply is read as an event stream or as JSON by its type
law took_ok:
  for ctype: String
  for text: String
  for status: U32
  {Client.took.ok(ctype, text, True{}, status)
    == Client.body(Client.is.sse(ctype), text) : Rpc.Reply}

# LAW: an event stream is read as the first reply of its messages
law body_sse:
  for text: String
  {Client.body(True{}, text) == Client.first(Sse.messages(text),
    Rpc.Unread{"the event stream has no message"}) : Rpc.Reply}

# LAW: any other body is the JSON text
law body_json:
  for text: String
  {Client.body(False{}, text) == Rpc.read(text) : Rpc.Reply}

# LAW: a result is the reply, whatever comes after it
law stream_got:
  for one: String
  for +rest: List<&2, String>
  for last: Rpc.Reply
  for id: Value.Json
  for result: Value.Json
  for e: {Rpc.read(one) == Rpc.Got{id, result} : Rpc.Reply}
  {Client.first(one <> rest, last) == Rpc.Got{id, result} : Rpc.Reply}

# LAW: and so is an error
law stream_refused:
  for one: String
  for +rest: List<&2, String>
  for last: Rpc.Reply
  for id: Value.Json
  for code: String
  for text: String
  for e: {Rpc.read(one) == Rpc.Refused{id, code, text} : Rpc.Reply}
  {Client.first(one <> rest, last) == Rpc.Refused{id, code, text}
    : Rpc.Reply}

# LAW: a message that is neither is passed over, for the reason it gives
law stream_passed:
  for one: String
  for +rest: List<&2, String>
  for last: Rpc.Reply
  for +why: String
  for e: {Rpc.read(one) == Rpc.Unread{why} : Rpc.Reply}
  {Client.first(one <> rest, last) == Client.first(rest, Rpc.Unread{why})
    : Rpc.Reply}

# LAW: with no message left, the last reason stands
law stream_over:
  for last: Rpc.Reply
  {Client.first([], last) == last : Rpc.Reply}

# LAW: a stream's messages are those of its lines, read in order from none
law sse_messages:
  for body: String
  {Sse.messages(body) == Sse.fin(Sse.lines(String.lines(Sse.ends(
    Sse.unmarked(body), False{})), Sse.Sse{None{}, "", []}))
    : List<&2, String>}

# LAW: a byte order mark at the start is dropped
law sse_mark:
  for +rest: String
  {Sse.unmarked(SCon{Chr{65279}, rest}) == rest : String}

# LAW: any other text is as it is
law sse_no_mark:
  for +cp: U32
  for +rest: String
  for e: {U32.is_eq(cp, 65279) == False{} : Bool}
  {Sse.unmarked(SCon{Chr{cp}, rest}) == SCon{Chr{cp}, rest} : String}

# LAW: a `\r` ends a line
law sse_ends_cr:
  for +rest: String
  for after: Bool
  {Sse.ends(SCon{'\r', rest}, after) == SCon{'\n', Sse.ends(rest, True{})}
    : String}

# LAW: a `\n` after it is the same end
law sse_ends_crlf:
  for +rest: String
  {Sse.ends(SCon{'\n', rest}, True{}) == Sse.ends(rest, False{}) : String}

# LAW: any other `\n` ends a line
law sse_ends_lf:
  for +rest: String
  {Sse.ends(SCon{'\n', rest}, False{}) == SCon{'\n', Sse.ends(rest, False{})}
    : String}

# LAW: any other char is as it is
law sse_ends_other:
  for +ch: Char
  for +rest: String
  for +after: Bool
  for ec: {Char.is_eq(ch, '\r') == False{} : Bool}
  for el: {Char.is_eq(ch, '\n') == False{} : Bool}
  {Sse.ends(SCon{ch, rest}, after) == SCon{ch, Sse.ends(rest, False{})}
    : String}

# LAW: the lines are read one after the other
law sse_lines:
  for l: String
  for rest: List<&2, String>
  for text: Sse.Sse
  {Sse.lines(l <> rest, text) == Sse.lines(rest, Sse.line(text, l)) : Sse.Sse}

# LAW: a data line adds its value to the event, less one space
law sse_data:
  for cur: Maybe<&2, String>
  for kind: String
  for past: List<&2, String>
  for x: String
  {Sse.line(Sse.Sse{cur, kind, past}, "data: " ++ x)
    == Sse.Sse{Sse.more(cur, x), kind, past} : Sse.Sse}

# LAW: one with no colon adds an empty value
law sse_data_bare:
  for cur: Maybe<&2, String>
  for kind: String
  for past: List<&2, String>
  {Sse.line(Sse.Sse{cur, kind, past}, "data") == Sse.Sse{Sse.more(cur, ""),
    kind, past} : Sse.Sse}

# LAW: an event line is the event's type
law sse_event:
  for cur: Maybe<&2, String>
  for kind: String
  for past: List<&2, String>
  for x: String
  {Sse.line(Sse.Sse{cur, kind, past}, "event: " ++ x)
    == Sse.Sse{cur, x, past} : Sse.Sse}

# LAW: a line of no field read changes nothing
law sse_other:
  for cur: Maybe<&2, String>
  for kind: String
  for past: List<&2, String>
  for +line: String
  for eb: {String.is_empty(line) == False{} : Bool}
  for ed: {Sse.field(line, "data") == None{} : Maybe<&2, String>}
  for ee: {Sse.field(line, "event") == None{} : Maybe<&2, String>}
  {Sse.line(Sse.Sse{cur, kind, past}, line) == Sse.Sse{cur, kind, past}
    : Sse.Sse}

# LAW: a line is of a field when it is the name, or starts with it and a colon
law sse_field_none:
  for +line: String
  for +name: String
  for e: {String.eq(line, name) == False{} : Bool}
  for s: {String.starts_with(line, name ++ ":") == False{} : Bool}
  {Sse.field(line, name) == None{} : Maybe<&2, String>}

# LAW: a blank line ends an event
law sse_end:
  for cur: Maybe<&2, String>
  for +kind: String
  for past: List<&2, String>
  {Sse.line(Sse.Sse{cur, kind, past}, "") == Sse.Sse{None{}, "", Sse.end(cur,
    kind, past)} : Sse.Sse}

# LAW: and so does the end of the stream; the messages are in order
law sse_fin:
  for cur: Maybe<&2, String>
  for +kind: String
  for past: List<&2, String>
  {Sse.fin(Sse.Sse{cur, kind, past}) == List.reverse(&2, String, Sse.end(cur,
    kind, past)) : List<&2, String>}

# LAW: the data of a message is one more message
law sse_end_message:
  for d: String
  for +kind: String
  for past: List<&2, String>
  for e: {Sse.message(kind) == True{} : Bool}
  {Sse.end(Some{d}, kind, past) == d <> past : List<&2, String>}

# LAW: that of an event of another type is none
law sse_end_other:
  for cur: Maybe<&2, String>
  for +kind: String
  for past: List<&2, String>
  for e: {Sse.message(kind) == False{} : Bool}
  {Sse.end(cur, kind, past) == past : List<&2, String>}

# LAW: nor is an event with no data
law sse_end_bare:
  for +kind: String
  for past: List<&2, String>
  {Sse.end(None{}, kind, past) == past : List<&2, String>}

# LAW: an event is a message when it has no type or the type `message`
law sse_message:
  for +kind: String
  {Sse.message(kind) == Bool.or(String.is_empty(kind), String.eq(kind,
    "message")) : Bool}

# LAW: an event's data lines are joined by newlines
law sse_more:
  for d: String
  for x: String
  {Sse.more(Some{d}, x) == Some{d ++ "\n" ++ x} : Maybe<&2, String>}
