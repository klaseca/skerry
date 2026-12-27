///|
/// Root/provider-owned rule lookup. Each concrete family has one readonly
/// signal; unrelated theme changes do not invalidate its consumers.
struct StyleSheet {
  id : Int32
  styles : Ref[Styles]
  entries : Map[String, SheetEntry]
  tokens : Map[TokenKey, @reactive.Signal[Array[(Int32, StyleDeclaration)]]]
  missing : @reactive.Signal[Int32]
}

///|
let next_style_sheet_id : Ref[Int32] = Ref(0)

///|
priv struct SheetEntry {
  witness : () -> Unit
  payload : StylePayload
  update : (SheetEntry, Styles) -> Bool
  mut dynamic : Bool
  observers : Map[Int64, (Bool) -> Unit]
  mut next_id : Int64
}

///|
pub fn StyleSheet::StyleSheet(styles : Styles) -> StyleSheet {
  let id = next_style_sheet_id.val
  next_style_sheet_id.val = id + 1
  {
    id,
    styles: Ref(styles),
    entries: {},
    tokens: {},
    missing: @reactive.signal(0),
  }
}

///|
pub fn StyleSheet::set(self : StyleSheet, styles : Styles) -> Unit {
  guard self.styles.val != styles else { return }
  let previous = self.styles.val
  self.styles.val = styles
  let entries = self.entries.values().to_array()
  let changed : Array[SheetEntry] = []
  @reactive.batch(fn() {
    // Missing tokens share a subscription until a new key appears.
    let index = styles.token_index()
    if index.keys().any(key => !previous.token_index().contains(key)) {
      self.missing.update(n => n + 1)
    }
    for key in self.tokens.keys().to_array() {
      let signal = self.tokens.get(key).unwrap()
      let next = index.get(key).unwrap_or([])
      if next.is_empty() {
        self.tokens.remove(key)
      }
      if signal.peek() != next {
        signal.set(next)
      }
    }
    for entry in entries {
      if (entry.update)(entry, styles) {
        changed.push(entry)
      }
    }
  })
  for entry in changed {
    // A callback can remove a pending observer or register a new one.
    for id in entry.observers.keys().to_array() {
      if entry.observers.get(id) is Some(notify) {
        notify(entry.dynamic)
      }
    }
  }
}

///|
pub fn[T : StyleSpec] StyleSheet::get(self : StyleSheet) -> ReadOnlyArray[T] {
  let key = describe_style((panic : () -> Ref[T]))
  let witness = StyleWitness::witness((panic : () -> Ref[T]))
  let value : @reactive.Signal[ReadOnlyArray[T]] = match self.entries.get(key) {
    Some(entry) if physical_equal(witness, entry.witness) => {
      let value : Ref[@reactive.Signal[ReadOnlyArray[T]]] = restore_style(
        entry.payload,
      )
      value.val
    }
    _ => {
      let rules : ReadOnlyArray[T] = self.styles.val.get()
      let value = @reactive.signal(rules)
      self.entries.set(key, {
        dynamic: has_dynamic_rule(rules),
        observers: {},
        next_id: 0L,
        witness,
        payload: erase_style(Ref(value)),
        update: fn(entry, styles) {
          let next = styles.get()
          if value.peek() != next {
            entry.dynamic = has_dynamic_rule(next)
            value.set(next)
            true
          } else {
            false
          }
        },
      })
      value
    }
  }
  value.get()
}

///|
fn[T : StyleSpec] has_dynamic_rule(rules : ReadOnlyArray[T]) -> Bool {
  rules.any(rule => source_kind(rule) is Dynamic)
}

///|
/// Observe changes to a family without allocating an effect per static node.
pub fn[T : StyleSpec] StyleSheet::observe(
  self : StyleSheet,
  _type : () -> Ref[T],
  receive : (Bool) -> Unit,
) -> () -> Unit {
  ignore(@reactive.untracked(fn() -> ReadOnlyArray[T] { self.get() }))
  let key = describe_style((panic : () -> Ref[T]))
  let entry = self.entries.get(key).unwrap()
  let id = entry.next_id
  entry.next_id += 1L
  entry.observers[id] = receive
  receive(entry.dynamic)
  let registration = Ref(Some(entry))
  fn() {
    guard registration.val is Some(entry) else { return }
    registration.val = None
    entry.observers.remove(id)
  }
}

///|
fn StyleSheet::token_rules(
  self : StyleSheet,
  key : TokenKey,
) -> Array[(Int32, StyleDeclaration)] {
  if self.tokens.get(key) is Some(signal) {
    return signal.get()
  }
  let rules = self.styles.val.token_index().get(key).unwrap_or([])
  if rules.is_empty() {
    ignore(self.missing.get())
    return rules
  }
  let signal = @reactive.signal(rules)
  self.tokens.set(key, signal)
  signal.get()
}
