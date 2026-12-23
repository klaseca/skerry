///|
pub struct Checkbox {
  priv root : @elements.Flex
  priv checked : @reactive.Signal[Bool]
  priv properties : @view.ViewProperties
  priv name : &@value.StringValue?
  priv change : ((@foundation.ChangeEvent[Bool]) -> Unit)?
}

///|
/// A focusable row for decorative content. Supply a name for assistive technology.
pub fn checkbox(checked : @reactive.Signal[Bool]) -> Checkbox {
  {
    root: @elements.row().style(@elements.FlexStyle().align_items(Center)),
    checked,
    change: None,
    properties: Default::default(),
    name: None,
  }
}

///|
pub fn Checkbox::style(
  self : Checkbox,
  style : @elements.FlexStyle,
) -> Checkbox {
  { ..self, root: self.root.style(style), }
}

///|
pub fn Checkbox::child(self : Checkbox, child : &@view.Content) -> Checkbox {
  { ..self, root: self.root.child(child), }
}

///|
pub fn Checkbox::children(
  self : Checkbox,
  children : Array[&@view.Content],
) -> Checkbox {
  { ..self, root: self.root.children(children), }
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
  let root = self.root.build()
  @control_action.checkbox(
    root,
    self.properties,
    self.checked,
    self.change,
    name?=self.name,
  )
}
