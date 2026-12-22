///|
pub struct Button {
  priv child : &@view.Content
  priv name : &@value.StringValue?
  priv properties : @view.ViewProperties
}

///|
/// Decorate one non-interactive child. Provide an accessible name for
/// icons and compositions. Text leaves can reuse their applied labels.
pub fn button(child : &@view.Content) -> Button {
  { child, name: None, properties: Default::default(), }
}

///|
pub fn Button::accessible_name(
  self : Button,
  value : &@value.StringValue,
) -> Button {
  { ..self, name: Some(value), }
}

///|
pub impl @view.Interactive for Button

///|
pub extend Button with @view.Interactive::{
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
pub impl @view.Element for Button with fn properties(self) {
  self.properties
}

///|
pub impl @view.Element for Button with fn with_properties(self, properties) {
  { ..self, properties, }
}

///|
pub extend Button with @view.Element::{
  disabled,
  debug,
  component,
  clip,
  translated,
}

///|
pub extend Button with @view.Content::{build}

///|
pub impl @view.Content for Button with fn build(self) {
  self.properties
  .apply_interactive(self.child)
  .semantics(Button, accessible_name?=self.name)
}
