///|
struct Button {
  root : @elements.Flex
  name : &@value.StringValue?
  properties : @view.ViewProperties
}

///|
/// A focusable row for decorative content. Supply a name for assistive technology.
pub fn button() -> Button {
  { root: centered_row, properties: Default::default(), name: None, }
}

///|
let centered_row : @elements.Flex = @elements.row().style(
  @elements.FlexStyle().align_items(Center).justify_content(Center),
)

///|
pub fn Button::style(self : Button, style : @elements.FlexStyle) -> Button {
  { ..self, root: self.root.style(style), }
}

///|
pub fn Button::child(self : Button, child : &@view.Content) -> Button {
  { ..self, root: self.root.child(child), }
}

///|
pub fn Button::children(
  self : Button,
  children : Array[&@view.Content],
) -> Button {
  { ..self, root: self.root.children(children), }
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
  let root = self.root.build()
  @control_action.button(root, self.properties, name?=self.name)
}
