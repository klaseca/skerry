///|
pub struct Checkbox {
  priv child : &@view.Content
  priv checked : @reactive.Signal[Bool]
  priv properties : @view.ViewProperties
  priv name : &@value.StringValue?
  priv change : ((@foundation.ChangeEvent[Bool]) -> Unit)?
}

///|
/// Use the same signal for the decorative content and the default action.
pub fn checkbox(
  checked : @reactive.Signal[Bool],
  child : &@view.Content,
) -> Checkbox {
  { child, checked, properties: Default::default(), name: None, change: None, }
}

///|
pub fn Checkbox::accessible_name(
  self : Checkbox,
  name : &@value.StringValue,
) -> Checkbox {
  { ..self, name: Some(name), }
}

///|
pub fn Checkbox::on_change(
  self : Checkbox,
  f : (@foundation.ChangeEvent[Bool]) -> Unit,
) -> Checkbox {
  { ..self, change: Some(f), }
}

///|
pub impl @view.Interactive for Checkbox

///|
pub extend Checkbox with @view.Interactive::{
  on_click,
  on_focus,
  on_blur,
  on_key_down,
  on_text_input,
  on_pointer_down,
  on_pointer_move,
  on_pointer_up,
  on_pointer_cancel,
  on_hover,
}

///|
pub impl @view.Element for Checkbox with fn properties(self) {
  self.properties
}

///|
pub impl @view.Element for Checkbox with fn with_properties(self, properties) {
  { ..self, properties, }
}

///|
pub extend Checkbox with @view.Element::{
  disabled,
  debug,
  component,
  clip,
  translated,
}

///|
pub extend Checkbox with @view.Content::{build}

///|
pub impl @view.Content for Checkbox with fn build(self) {
  let child = self.child.build()
  let id = child.node_id_at_path([]).unwrap()
  self.properties
  .apply_interactive(child, editable=true, activate=fn() {
    let next = !self.checked.get()
    ignore(
      @view.dispatch_change(id, next, self.change, fn() {
        self.checked.set(next)
      }),
    )
  })
  .semantics(Checkbox, checked=self.checked, accessible_name?=self.name)
}
