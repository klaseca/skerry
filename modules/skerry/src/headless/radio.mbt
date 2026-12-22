///|
pub struct Radio {
  priv child : &@view.Content
  priv selected : @reactive.Signal[Bool]
  priv properties : @view.ViewProperties
  priv name : &@value.StringValue?
  priv change : ((@foundation.ChangeEvent[Bool]) -> Unit)?
}

///|
/// A standalone radio can be selected but cannot clear itself.
pub fn radio(
  selected : @reactive.Signal[Bool],
  child : &@view.Content,
) -> Radio {
  { child, selected, properties: Default::default(), name: None, change: None, }
}

///|
pub fn Radio::accessible_name(
  self : Radio,
  name : &@value.StringValue,
) -> Radio {
  { ..self, name: Some(name), }
}

///|
pub fn Radio::on_change(
  self : Radio,
  f : (@foundation.ChangeEvent[Bool]) -> Unit,
) -> Radio {
  { ..self, change: Some(f), }
}

///|
pub impl @view.Interactive for Radio

///|
pub extend Radio with @view.Interactive::{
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
pub impl @view.Element for Radio with fn properties(self) {
  self.properties
}

///|
pub impl @view.Element for Radio with fn with_properties(self, properties) {
  { ..self, properties, }
}

///|
pub extend Radio with @view.Element::{
  disabled,
  debug,
  component,
  clip,
  translated,
}

///|
pub extend Radio with @view.Content::{build}

///|
pub impl @view.Content for Radio with fn build(self) {
  let child = self.child.build()
  let id = child.node_id_at_path([]).unwrap()
  self.properties
  .apply_interactive(child, editable=true, activate=fn() {
    if self.selected.get() {
      return
    }
    ignore(
      @view.dispatch_change(id, true, self.change, fn() {
        self.selected.set(true)
      }),
    )
  })
  .semantics(Radio, selected=self.selected, accessible_name?=self.name)
}
