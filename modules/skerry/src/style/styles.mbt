///|
/// Ordered rules selected by style type and optionally by token identity.
/// Repeated rules remain separate normal/state layers.
struct Styles {
  declarations : Array[StyleDeclaration]
  lookups : Map[String, StyleLookup]
  mut index : Map[TokenKey, Array[(Int32, StyleDeclaration)]]?
}

///|
pub fn Styles::Styles() -> Styles {
  { declarations: [], lookups: {}, index: None, }
}

///|
pub fn[T : StyleSpec] Styles::add(self : Styles, value : T) -> Styles {
  {
    declarations: [..self.declarations, StyleDeclaration(value)],
    lookups: {},
    index: None,
  }
}

///|
pub fn Styles::merge(self : Styles, other : Styles) -> Styles {
  if self.declarations.is_empty() {
    return other
  }
  if other.declarations.is_empty() {
    return self
  }
  {
    declarations: [..self.declarations, ..other.declarations],
    lookups: {},
    index: None,
  }
}

///|
pub fn Styles::iter(self : Styles) -> Iter[StyleDeclaration] {
  self.declarations.iter()
}

///|
/// Data-only rules. Unmaterialized reactive rules are omitted: diagnostics must
/// never call their producers. Painted nodes expose their resolved style layers.
pub fn Styles::snapshot(self : Styles) -> Styles {
  {
    declarations: self.declarations
    .iter()
    .filter_map(value => value.static_snapshot())
    .to_array(),
    lookups: {},
    index: None,
  }
}

///|
/// Read either the rules for one token or the unkeyed rules for the type.
pub fn[T] Styles::get(
  self : Styles,
  token? : StyleToken[T],
) -> ReadOnlyArray[T] {
  if token is Some(token) {
    return ReadOnlyArray::from_iter(
      self
      .token_index()
      .get(token.key)
      .unwrap_or([])
      .iter()
      .filter_map(rule => rule.1.get()),
    )
  }
  let key = describe_style((panic : () -> Ref[T]))
  let witness = StyleWitness::witness((panic : () -> Ref[T]))
  if self.lookups.get(key) is Some(entry) &&
    physical_equal(witness, entry.witness) {
    let value : Ref[ReadOnlyArray[T]] = restore_style(entry.payload)
    return value.val
  }
  let value = ReadOnlyArray::from_iter(
    self.declarations
    .iter()
    .filter_map(declaration => {
      if declaration.token is None {
        declaration.get()
      } else {
        None
      }
    }),
  )
  self.lookups.set(key, { witness, payload: erase_style(Ref(value)), })
  value
}

///|
pub extend Styles with Eq::{equal, not_equal}

///|
pub extend Styles with Debug::{to_repr}

///|
priv struct StyleLookup {
  witness : () -> Unit
  payload : StylePayload
}

///|
pub impl Eq for Styles with fn equal(a, b) {
  a.declarations == b.declarations
}

///|
pub impl Debug for Styles with fn to_repr(value) {
  Repr(value.declarations)
}

///|
/// Index only declared keys. The position in the full sheet identifies the rule
/// even when two distinct tokens share a diagnostic name.
fn Styles::token_index(
  self : Styles,
) -> Map[TokenKey, Array[(Int32, StyleDeclaration)]] {
  if self.index is Some(index) {
    return index
  }
  let index : Map[TokenKey, Array[(Int32, StyleDeclaration)]] = Map([])
  for position, declaration in self.declarations {
    if declaration.token is Some(key) {
      match index.get(key) {
        Some(rules) => rules.push((position, declaration))
        None => index.set(key, [(position, declaration)])
      }
    }
  }
  self.index = Some(index)
  index
}
