///|
pub fn button(
  child : @view.View,
  properties : @view.ViewProperties,
  name? : &@value.StringValue,
) -> @view.View {
  properties.apply_interactive(child).semantics(Button, accessible_name?=name)
}

///|
pub fn checkbox(
  child : @view.View,
  properties : @view.ViewProperties,
  checked : @reactive.Signal[Bool],
  change : ((@foundation.ChangeEvent[Bool]) -> Unit)?,
  name? : &@value.StringValue,
) -> @view.View {
  let id = child.node_id_at_path([]).unwrap()
  properties
  .apply_interactive(child, editable=true, activate=fn() {
    let next = !checked.get()
    ignore(@view.dispatch_change(id, next, change, fn() { checked.set(next) }))
  })
  .semantics(Checkbox, checked~, accessible_name?=name)
}

///|
pub fn radio(
  child : @view.View,
  properties : @view.ViewProperties,
  selected : @reactive.Signal[Bool],
  change : ((@foundation.ChangeEvent[Bool]) -> Unit)?,
  name? : &@value.StringValue,
) -> @view.View {
  let id = child.node_id_at_path([]).unwrap()
  properties
  .apply_interactive(child, editable=true, activate=fn() {
    if selected.get() {
      return
    }
    ignore(@view.dispatch_change(id, true, change, fn() { selected.set(true) }))
  })
  .semantics(Radio, selected~, accessible_name?=name)
}
