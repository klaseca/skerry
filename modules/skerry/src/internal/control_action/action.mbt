///|
pub fn checkbox(
  child : @view.View,
  properties : @view.ViewProperties,
  checked : @reactive.Signal[Bool],
  change : ((@foundation.ChangeEvent[Bool]) -> Unit)?,
) -> @view.View {
  let id = child.node_id()
  properties
  .apply_interactive(child, editable=true, activate=fn() {
    let next = !checked.get()
    ignore(@view.dispatch_change(id, next, change, fn() { checked.set(next) }))
  })
  .semantics(Checkbox, checked~)
}

///|
pub fn radio(
  child : @view.View,
  properties : @view.ViewProperties,
  selected : @reactive.Signal[Bool],
  change : ((@foundation.ChangeEvent[Bool]) -> Unit)?,
) -> @view.View {
  let id = child.node_id()
  properties
  .apply_interactive(child, editable=true, activate=fn() {
    if selected.get() {
      return
    }
    ignore(@view.dispatch_change(id, true, change, fn() { selected.set(true) }))
  })
  .semantics(Radio, selected~)
}
