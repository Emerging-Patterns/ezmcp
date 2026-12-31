# an array's items are the list it was built from. ezjson guarantees it
# (its laws/ItemsGivesElements.bend) but publishes no proof to import, so it
# is proved here from ezjson's code: only the proofs below name its internals.
import Base
import ezjson@1.15.0.0/src/value.bend as Value

# the array cells of a list, in its order
def cells(xs: List<&2, Value.Json>) -> Value.Json:
  match xs:
    case []:
      Value.JNil{}
    case h <> t:
      Value.JCons{h, cells(t)}

# the cells arr.go gives, turned around, follow the ones it was given
def eq.arr_go(
  xs: List<&2, Value.Json>,
  +acc: Value.Json
) -> {Value.reverse(Value.arr.go(xs, acc), Value.JNil{}) == Value.reverse(acc, cells(xs)) : Value.Json}:
  match xs:
    case []:
      {==}
    case +h <> +t:
      eq.arr_go(t, Value.JCons{h, acc})

# the items items.go gives, turned around, follow the ones it was given
def eq.items_go(
  xs: List<&2, Value.Json>,
  +acc: List<&2, Value.Json>
) -> {List.reverse.go(&2, Value.Json, Value.items.go(cells(xs), acc), [])
  == List.reverse.go(&2, Value.Json, acc, xs) : List<&2, Value.Json>}:
  match xs:
    case []:
      {==}
    case +h <> +t:
      eq.items_go(t, h <> acc)

# an array's items are the list it was built from
def eq.items_arr(
  +xs: List<&2, Value.Json>
) -> {Value.items(Value.arr(xs)) == xs : List<&2, Value.Json>}:
  Equal.trans(List<&2, Value.Json>, Value.items(Value.arr(xs)), Value.items(Value.JArr{cells(xs)}), xs,
    Equal.cong(Value.Json, List<&2, Value.Json>, c => Value.items(Value.JArr{c}),
      Value.reverse(Value.arr.go(xs, Value.JNil{}), Value.JNil{}), cells(xs), eq.arr_go(xs, Value.JNil{})),
    eq.items_go(xs, []))
