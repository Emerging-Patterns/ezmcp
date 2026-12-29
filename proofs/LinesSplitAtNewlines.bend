# proofs of laws/LinesSplitAtNewlines.bend
import Base
import ../src/line.bend as Line
import ../laws/LinesSplitAtNewlines.bend as Laws
import ./lemmas/BoolCharStringFacts.bend as M1

# --- lists and Bool ---

def eq.and.left(
  u: Bool,
  v: Bool,
  e: {Bool.and(u, v) == True{} : Bool}
) -> {u == True{} : Bool}:
  match u:
    case True{}:
      {==}
    case False{}:
      e

def eq.and.right(
  u: Bool,
  v: Bool,
  e: {Bool.and(u, v) == True{} : Bool}
) -> {v == True{} : Bool}:
  match u:
    case True{}:
      e
    case False{}:
      M1.absurd(&2, {v == True{} : Bool}, e)

def eq.append_nil(
  xs: List<&2, U32>
) -> {List.append(&2, U32, xs, []) == xs : List<&2, U32>}:
  match xs:
    case []:
      {==}
    case h <> t:
      Equal.cong(List<&2, U32>, List<&2, U32>, r => h <> r,
        List.append(&2, U32, t, []), t, eq.append_nil(t))

def eq.append_assoc(
  xs: List<&2, U32>,
  ys: List<&2, U32>,
  zs: List<&2, U32>
) -> {List.append(&2, U32, List.append(&2, U32, xs, ys), zs)
  == List.append(&2, U32, xs, List.append(&2, U32, ys, zs)) : List<&2, U32>}:
  match xs:
    case []:
      {==}
    case h <> t:
      Equal.cong(List<&2, U32>, List<&2, U32>, r => h <> r,
        List.append(&2, U32, List.append(&2, U32, t, ys), zs),
        List.append(&2, U32, t, List.append(&2, U32, ys, zs)),
        eq.append_assoc(t, ys, zs))

# --- stdio lines ---

def split.flat_put(
  b: U32,
  ps: List<&2, List<&2, U32>>
) -> {Laws.flat(Line.split.put(b, ps)) == b <> Laws.flat(ps) : List<&2, U32>}:
  match ps:
    case []:
      {==}
    case p <> rest:
      {==}

def split.flat_at(
  b: U32,
  ps: List<&2, List<&2, U32>>,
  c: Bool
) -> {Laws.flat(Line.split.at(b, ps, c)) == b <> Laws.flat(ps) : List<&2, U32>}:
  match c:
    case True{}:
      {==}
    case False{}:
      split.flat_put(b, ps)

def split.ok_true(
  b: U32,
  ps: List<&2, List<&2, U32>>,
  e: {Line.nl(b) == True{} : Bool},
  h: {Laws.pieces.ok(ps) == True{} : Bool}
) -> {Laws.pieces.ok([b] <> ps) == True{} : Bool}:
  match ps:
    case []:
      M1.absurd(&2, {Laws.pieces.ok([[b]]) == True{} : Bool}, h)
    case q <> more:
      f = Equal.sym(Bool, Line.nl(b), True{}, e)
      %f : {Bool.and(_, Laws.pieces.ok.at(more, q)) == True{} : Bool}
      h

def split.ok_false.line(
  b: U32,
  p: List<&2, U32>,
  q: List<&2, U32>,
  more: List<&2, List<&2, U32>>,
  e: {Line.nl(b) == False{} : Bool},
  h: {Bool.and(Laws.line.ok(p), Laws.pieces.ok.at(more, q)) == True{} : Bool}
) -> {Bool.and(Laws.line.ok(b <> p), Laws.pieces.ok.at(more, q)) == True{} : Bool}:
  match p:
    case []:
      M1.absurd(&2, {Bool.and(Laws.line.ok([b]), Laws.pieces.ok.at(more, q))
        == True{} : Bool}, h)
    case c <> u:
      f = Equal.sym(Bool, Line.nl(b), False{}, e)
      %f : {Bool.and(Bool.and(Bool.not(_), Laws.line.ok.at(u, c)),
        Laws.pieces.ok.at(more, q)) == True{} : Bool}
      h

def split.ok_false.at(
  b: U32,
  p: List<&2, U32>,
  rest: List<&2, List<&2, U32>>,
  e: {Line.nl(b) == False{} : Bool},
  h: {Laws.pieces.ok.at(rest, p) == True{} : Bool}
) -> {Laws.pieces.ok.at(rest, b <> p) == True{} : Bool}:
  match rest:
    case []:
      f = Equal.sym(Bool, Line.nl(b), False{}, e)
      %f : {Bool.and(Bool.not(_), Laws.clean.one(p)) == True{} : Bool}
      h
    case q <> more:
      split.ok_false.line(b, p, q, more, e, h)

def split.ok_false(
  b: U32,
  ps: List<&2, List<&2, U32>>,
  e: {Line.nl(b) == False{} : Bool},
  h: {Laws.pieces.ok(ps) == True{} : Bool}
) -> {Laws.pieces.ok(Line.split.put(b, ps)) == True{} : Bool}:
  match ps:
    case []:
      M1.absurd(&2, {Laws.pieces.ok(Line.split.put(b, [])) == True{} : Bool}, h)
    case p <> rest:
      split.ok_false.at(b, p, rest, e, h)

def split.ok_at(
  b: U32,
  ps: List<&2, List<&2, U32>>,
  c: Bool,
  e: {Line.nl(b) == c : Bool},
  h: {Laws.pieces.ok(ps) == True{} : Bool}
) -> {Laws.pieces.ok(Line.split.at(b, ps, c)) == True{} : Bool}:
  match c:
    case True{}:
      split.ok_true(b, ps, e, h)
    case False{}:
      split.ok_false(b, ps, e, h)

def cut.glue_cons(
  p: List<&2, U32>,
  c: Line.Cut
) -> {Laws.glue(Line.cut.cons(p, c)) == List.append(&2, U32, p, Laws.glue(c)) : List<&2, U32>}:
  match c:
    case Line.Cut{ls, r}:
      eq.append_assoc(p, Laws.flat(ls), r)

def cut.glue_go(
  rest: List<&2, List<&2, U32>>,
  +p: List<&2, U32>
) -> {Laws.glue(Line.cut.go(rest, p)) == Laws.flat(p <> rest) : List<&2, U32>}:
  match rest:
    case []:
      Equal.sym(List<&2, U32>, List.append(&2, U32, p, []), p,
        eq.append_nil(p))
    case +q <> +more:
      Equal.trans(List<&2, U32>, Laws.glue(Line.cut.cons(p, Line.cut.go(more, q))),
        List.append(&2, U32, p, Laws.glue(Line.cut.go(more, q))),
        List.append(&2, U32, p, Laws.flat(q <> more)),
        cut.glue_cons(p, Line.cut.go(more, q)),
        Equal.cong(List<&2, U32>, List<&2, U32>, x => List.append(&2, U32, p, x),
          Laws.glue(Line.cut.go(more, q)), Laws.flat(q <> more),
          cut.glue_go(more, q)))

def cut.glue_of(
  ps: List<&2, List<&2, U32>>
) -> {Laws.glue(Line.cut.of(ps)) == Laws.flat(ps) : List<&2, U32>}:
  match ps:
    case []:
      {==}
    case p <> rest:
      cut.glue_go(rest, p)

def cut.lines_cons(
  p: List<&2, U32>,
  c: Line.Cut
) -> {Laws.cut.lines(Line.cut.cons(p, c)) == p <> Laws.cut.lines(c) : List<&2, List<&2, U32>>}:
  match c:
    case Line.Cut{ls, r}:
      {==}

def cut.rest_cons(
  p: List<&2, U32>,
  c: Line.Cut
) -> {Laws.cut.rest(Line.cut.cons(p, c)) == Laws.cut.rest(c) : List<&2, U32>}:
  match c:
    case Line.Cut{ls, r}:
      {==}

def cut.lines_go(
  rest: List<&2, List<&2, U32>>,
  +p: List<&2, U32>,
  +h: {Laws.pieces.ok.at(rest, p) == True{} : Bool}
) -> {Laws.lines.ok(Laws.cut.lines(Line.cut.go(rest, p))) == True{} : Bool}:
  match rest:
    case []:
      {==}
    case +q <> +more:
      l = Equal.sym(Bool, Laws.line.ok(p), True{},
        eq.and.left(Laws.line.ok(p), Laws.pieces.ok.at(more, q), h))
      r = cut.lines_go(more, q,
        eq.and.right(Laws.line.ok(p), Laws.pieces.ok.at(more, q), h))
      c = Equal.sym(List<&2, List<&2, U32>>,
        Laws.cut.lines(Line.cut.cons(p, Line.cut.go(more, q))),
        p <> Laws.cut.lines(Line.cut.go(more, q)),
        cut.lines_cons(p, Line.cut.go(more, q)))
      %c : {Laws.lines.ok(_) == True{} : Bool}
      %l : {Bool.and(_, Laws.lines.ok(Laws.cut.lines(Line.cut.go(more, q))))
        == True{} : Bool}
      r

def cut.rest_go(
  rest: List<&2, List<&2, U32>>,
  +p: List<&2, U32>,
  h: {Laws.pieces.ok.at(rest, p) == True{} : Bool}
) -> {Laws.clean.one(Laws.cut.rest(Line.cut.go(rest, p))) == True{} : Bool}:
  match rest:
    case []:
      h
    case +q <> +more:
      r = cut.rest_go(more, q,
        eq.and.right(Laws.line.ok(p), Laws.pieces.ok.at(more, q), h))
      c = Equal.sym(List<&2, U32>,
        Laws.cut.rest(Line.cut.cons(p, Line.cut.go(more, q))),
        Laws.cut.rest(Line.cut.go(more, q)),
        cut.rest_cons(p, Line.cut.go(more, q)))
      %c : {Laws.clean.one(_) == True{} : Bool}
      r

def cut.lines_of(
  ps: List<&2, List<&2, U32>>,
  h: {Laws.pieces.ok(ps) == True{} : Bool}
) -> {Laws.lines.ok(Laws.cut.lines(Line.cut.of(ps))) == True{} : Bool}:
  match ps:
    case []:
      {==}
    case p <> rest:
      cut.lines_go(rest, p, h)

def cut.rest_of(
  ps: List<&2, List<&2, U32>>,
  h: {Laws.pieces.ok(ps) == True{} : Bool}
) -> {Laws.clean.one(Laws.cut.rest(Line.cut.of(ps))) == True{} : Bool}:
  match ps:
    case []:
      {==}
    case p <> rest:
      cut.rest_go(rest, p, h)

def Laws.split_flat(bs):
  match bs:
    case []:
      {==}
    case +b <> +t:
      Equal.trans(List<&2, U32>, Laws.flat(Line.split.at(b, Line.split(t),
        Line.nl(b))), b <> Laws.flat(Line.split(t)), b <> t,
        split.flat_at(b, Line.split(t), Line.nl(b)),
        Equal.cong(List<&2, U32>, List<&2, U32>, r => b <> r,
          Laws.flat(Line.split(t)), t, Laws.split_flat(t)))

def Laws.split_pieces(bs):
  match bs:
    case []:
      {==}
    case +b <> +t:
      split.ok_at(b, Line.split(t), Line.nl(b), {==}, Laws.split_pieces(t))

def Laws.cut_glue(bs):
  Equal.trans(List<&2, U32>, Laws.glue(Line.cut.of(Line.split(bs))),
    Laws.flat(Line.split(bs)), bs, cut.glue_of(Line.split(bs)),
    Laws.split_flat(bs))

def Laws.cut_lines(bs):
  cut.lines_of(Line.split(bs), Laws.split_pieces(bs))

def Laws.cut_rest(bs):
  cut.rest_of(Line.split(bs), Laws.split_pieces(bs))

# --- reads ---

# a cut with bytes before it
def front(p: List<&2, U32>, c: Line.Cut) -> Line.Cut:
  match c:
    case Line.Cut{[], r}:
      Line.Cut{[], List.append(&2, U32, p, r)}
    case Line.Cut{l <> m, r}:
      Line.Cut{List.append(&2, U32, p, l) <> m, r}

# the cut of bytes that follow one another
def join(a: Line.Cut, c: Line.Cut) -> Line.Cut:
  match a:
    case Line.Cut{ls, r}:
      Laws.more(ls, front(r, c))

# the cut of one more byte before others
def one(hit: Bool, b: U32, c: Line.Cut) -> Line.Cut:
  match hit:
    case True{}:
      Line.cut.cons([b], c)
    case False{}:
      front([b], c)

def front.cons(
  b: U32,
  p: List<&2, U32>,
  c: Line.Cut
) -> {Line.cut.cons(b <> p, c) == front([b], Line.cut.cons(p, c)) : Line.Cut}:
  match c:
    case Line.Cut{ls, r}:
      {==}

def step.go(
  b: U32,
  rest: List<&2, List<&2, U32>>,
  p: List<&2, U32>
) -> {Line.cut.go(rest, b <> p) == front([b], Line.cut.go(rest, p)) : Line.Cut}:
  match rest:
    case []:
      {==}
    case q <> more:
      front.cons(b, p, Line.cut.go(more, q))

def step.of(
  hit: Bool,
  b: U32,
  ps: List<&2, List<&2, U32>>,
  ok: {Laws.pieces.ok(ps) == True{} : Bool}
) -> {Line.cut.of(Line.split.at(b, ps, hit)) == one(hit, b, Line.cut.of(ps)) : Line.Cut}:
  match hit ps:
    case True{} Nil{}:
      M1.absurd(&2, {Line.Cut{[], [b]} == Line.Cut{[[b]], []} : Line.Cut}, ok)
    case True{} Con{q, more}:
      {==}
    case False{} Nil{}:
      {==}
    case False{} Con{p, rest}:
      step.go(b, rest, p)

# the cut of a byte and what follows is the byte's before the others' cut
def step(
  +b: U32,
  +t: List<&2, U32>
) -> {Line.cut(b <> t) == one(Line.nl(b), b, Line.cut(t)) : Line.Cut}:
  step.of(Line.nl(b), b, Line.split(t), Laws.split_pieces(t))

def front.nil(c: Line.Cut) -> {front([], c) == c : Line.Cut}:
  match c:
    case Line.Cut{[], r}:
      {==}
    case Line.Cut{l <> m, r}:
      {==}

def more.nil(c: Line.Cut) -> {Laws.more([], c) == c : Line.Cut}:
  match c:
    case Line.Cut{ls, r}:
      {==}

def cons.more(
  p: List<&2, U32>,
  ls: List<&2, List<&2, U32>>,
  c: Line.Cut
) -> {Line.cut.cons(p, Laws.more(ls, c)) == Laws.more(p <> ls, c) : Line.Cut}:
  match c:
    case Line.Cut{ms, r}:
      {==}

def front.more(
  p: List<&2, U32>,
  l: List<&2, U32>,
  m: List<&2, List<&2, U32>>,
  c: Line.Cut
) -> {front(p, Laws.more(l <> m, c)) == Laws.more(List.append(&2, U32, p, l) <> m, c) : Line.Cut}:
  match c:
    case Line.Cut{ms, r}:
      {==}

def front.front(
  p: List<&2, U32>,
  r: List<&2, U32>,
  c: Line.Cut
) -> {Laws.more([], front(List.append(&2, U32, p, r), c)) == front(p, Laws.more([], front(r, c))) : Line.Cut}:
  match c:
    case Line.Cut{[], s}:
      Equal.cong(List<&2, U32>, Line.Cut, x => Line.Cut{[], x},
        List.append(&2, U32, List.append(&2, U32, p, r), s),
        List.append(&2, U32, p, List.append(&2, U32, r, s)),
        eq.append_assoc(p, r, s))
    case Line.Cut{l <> +m, +s}:
      Equal.cong(List<&2, U32>, Line.Cut, x => Line.Cut{x <> m, s},
        List.append(&2, U32, List.append(&2, U32, p, r), l),
        List.append(&2, U32, p, List.append(&2, U32, r, l)),
        eq.append_assoc(p, r, l))

def one.join(
  hit: Bool,
  b: U32,
  a: Line.Cut,
  c: Line.Cut
) -> {one(hit, b, join(a, c)) == join(one(hit, b, a), c) : Line.Cut}:
  match hit a:
    case True{} Line.Cut{ls, r}:
      cons.more([b], ls, front(r, c))
    case False{} Line.Cut{[], r}:
      Equal.sym(Line.Cut, Laws.more([], front(b <> r, c)),
        front([b], Laws.more([], front(r, c))), front.front([b], r, c))
    case False{} Line.Cut{l <> m, r}:
      front.more([b], l, m, front(r, c))

# the cut of bytes after others is the two cuts joined
def cut.join(
  bs: List<&2, U32>,
  +xs: List<&2, U32>
) -> {Line.cut(List.append(&2, U32, bs, xs)) == join(Line.cut(bs), Line.cut(xs)) : Line.Cut}:
  match bs:
    case []:
      Equal.sym(Line.Cut, Laws.more([], front([], Line.cut(xs))), Line.cut(xs),
        Equal.trans(Line.Cut, Laws.more([], front([], Line.cut(xs))),
          front([], Line.cut(xs)), Line.cut(xs), more.nil(front([],
          Line.cut(xs))), front.nil(Line.cut(xs))))
    case +b <> +t:
      Equal.trans(Line.Cut, Line.cut(b <> List.append(&2, U32, t, xs)),
        one(Line.nl(b), b, Line.cut(List.append(&2, U32, t, xs))),
        join(Line.cut(b <> t), Line.cut(xs)), step(b, List.append(&2, U32, t,
        xs)), Equal.trans(Line.Cut, one(Line.nl(b), b, Line.cut(List.append(&2,
        U32, t, xs))), one(Line.nl(b), b, join(Line.cut(t), Line.cut(xs))),
        join(Line.cut(b <> t), Line.cut(xs)), Equal.cong(Line.Cut, Line.Cut,
        x => one(Line.nl(b), b, x), Line.cut(List.append(&2, U32, t, xs)),
        join(Line.cut(t), Line.cut(xs)), cut.join(t, xs)), Equal.trans(Line.Cut,
        one(Line.nl(b), b, join(Line.cut(t), Line.cut(xs))),
        join(one(Line.nl(b), b, Line.cut(t)), Line.cut(xs)),
        join(Line.cut(b <> t), Line.cut(xs)), one.join(Line.nl(b), b,
        Line.cut(t), Line.cut(xs)), Equal.cong(Line.Cut, Line.Cut,
        x => join(x, Line.cut(xs)), one(Line.nl(b), b, Line.cut(t)),
        Line.cut(b <> t), Equal.sym(Line.Cut, Line.cut(b <> t),
        one(Line.nl(b), b, Line.cut(t)), step(b, t))))))

# what is held, and bytes after it, are the held bytes and those
def joined.append(
  held: List<&2, List<&2, U32>>,
  +x: List<&2, U32>
) -> {Line.joined(held, x) == List.append(&2, U32, Line.joined(held, []), x) : List<&2, U32>}:
  match held:
    case []:
      {==}
    case +p <> +r:
      n = Equal.sym(List<&2, U32>, List.append(&2, U32, p, []), p,
        eq.append_nil(p))
      %n : {Line.joined(r, List.append(&2, U32, p, x)) == List.append(&2, U32,
        Line.joined(r, _), x) : List<&2, U32>}
      i = Equal.sym(List<&2, U32>, Line.joined(r, p), List.append(&2, U32,
        Line.joined(r, []), p), joined.append(r, p))
      %i : {Line.joined(r, List.append(&2, U32, p, x)) == List.append(&2, U32,
        _, x) : List<&2, U32>}
      Equal.trans(List<&2, U32>, Line.joined(r, List.append(&2, U32, p, x)),
        List.append(&2, U32, Line.joined(r, []), List.append(&2, U32, p, x)),
        List.append(&2, U32, List.append(&2, U32, Line.joined(r, []), p), x),
        joined.append(r, List.append(&2, U32, p, x)), Equal.sym(List<&2, U32>,
        List.append(&2, U32, List.append(&2, U32, Line.joined(r, []), p), x),
        List.append(&2, U32, Line.joined(r, []), List.append(&2, U32, p, x)),
        eq.append_assoc(Line.joined(r, []), p, x)))

def fed.held(fed: Line.Fed) -> List<&2, List<&2, U32>>:
  match fed:
    case Line.Fed{lines, held}:
      held

# what a read whose bytes are cut so leaves held
def kept(held: List<&2, List<&2, U32>>, c: Line.Cut) -> List<&2, List<&2, U32>>:
  fed.held(Line.feed.of(held, c))

def reads.step(
  +c: Line.Cut,
  +held: List<&2, List<&2, U32>>,
  +rest: List<&2, List<&2, U32>>,
  +x: Line.Cut,
  e: {Laws.reads(rest, kept(held, c)) == front(Line.joined(kept(held, c), []), x) : Line.Cut}
) -> {Laws.reads.at(Line.feed.of(held, c), got => Laws.reads(rest, got))
  == front(Line.joined(held, []), join(c, x)) : Line.Cut}:
  match c:
    case Line.Cut{[], +r}:
      f = Equal.sym(Line.Cut, Laws.reads(rest, r <> held),
        front(Line.joined(held, List.append(&2, U32, r, [])), x), e)
      %f : {Laws.more([], _) == front(Line.joined(held, []), Laws.more([],
        front(r, x))) : Line.Cut}
      n = Equal.sym(List<&2, U32>, List.append(&2, U32, r, []), r,
        eq.append_nil(r))
      %n : {Laws.more([], front(Line.joined(held, _), x))
        == front(Line.joined(held, []), Laws.more([], front(r, x))) : Line.Cut}
      j = Equal.sym(List<&2, U32>, Line.joined(held, r), List.append(&2, U32,
        Line.joined(held, []), r), joined.append(held, r))
      %j : {Laws.more([], front(_, x)) == front(Line.joined(held, []),
        Laws.more([], front(r, x))) : Line.Cut}
      front.front(Line.joined(held, []), r, x)
    case Line.Cut{+l <> +m, +r}:
      f = Equal.sym(Line.Cut, Laws.reads(rest, [r]), front(List.append(&2, U32,
        r, []), x), e)
      %f : {Laws.more(Line.joined(held, l) <> m, _) == front(Line.joined(held,
        []), Laws.more(l <> m, front(r, x))) : Line.Cut}
      n = Equal.sym(List<&2, U32>, List.append(&2, U32, r, []), r,
        eq.append_nil(r))
      %n : {Laws.more(Line.joined(held, l) <> m, front(_, x))
        == front(Line.joined(held, []), Laws.more(l <> m, front(r, x)))
        : Line.Cut}
      j = Equal.sym(List<&2, U32>, Line.joined(held, l), List.append(&2, U32,
        Line.joined(held, []), l), joined.append(held, l))
      %j : {Laws.more(_ <> m, front(r, x)) == front(Line.joined(held, []),
        Laws.more(l <> m, front(r, x))) : Line.Cut}
      Equal.sym(Line.Cut, front(Line.joined(held, []), Laws.more(l <> m,
        front(r, x))), Laws.more(List.append(&2, U32, Line.joined(held, []), l)
        <> m, front(r, x)), front.more(Line.joined(held, []), l, m, front(r,
        x)))

# reads after bytes held are the cut of the held bytes and all the others
def reads.held(
  chunks: List<&2, List<&2, U32>>,
  +held: List<&2, List<&2, U32>>
) -> {Laws.reads(chunks, held) == front(Line.joined(held, []), Line.cut(Laws.flat(chunks))) : Line.Cut}:
  match chunks:
    case []:
      Equal.cong(List<&2, U32>, Line.Cut, x => Line.Cut{[], x},
        Line.joined(held, []), List.append(&2, U32, Line.joined(held, []), []),
        Equal.sym(List<&2, U32>, List.append(&2, U32, Line.joined(held, []),
        []), Line.joined(held, []), eq.append_nil(Line.joined(held, []))))
    case +bs <> +rest:
      j = Equal.sym(Line.Cut, Line.cut(List.append(&2, U32, bs,
        Laws.flat(rest))), join(Line.cut(bs), Line.cut(Laws.flat(rest))),
        cut.join(bs, Laws.flat(rest)))
      %j : {Laws.reads.at(Line.feed(held, bs), got => Laws.reads(rest, got))
        == front(Line.joined(held, []), _) : Line.Cut}
      reads.step(Line.cut(bs), held, rest, Line.cut(Laws.flat(rest)),
        reads.held(rest, kept(held, Line.cut(bs))))

def Laws.feed_reads(chunks):
  Equal.trans(Line.Cut, Laws.reads(chunks, []), front([],
    Line.cut(Laws.flat(chunks))), Line.cut(Laws.flat(chunks)),
    reads.held(chunks, []), front.nil(Line.cut(Laws.flat(chunks))))
