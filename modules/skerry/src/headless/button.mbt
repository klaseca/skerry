///|
struct Button {
  root : @elements.Flex
  properties : @view.ViewProperties
}

///|
/// A focusable row for decorative content. Supply a name for assistive technology.
pub fn button() -> Button {
  { root: centered_row, properties: Default::default(), }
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
pub impl @view.Parent for Button with fn children(self, children) {
  { ..self, root: self.root.children(children), }
}

///|
pub extend Button with @view.Parent::{child, children}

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
  accessible_name,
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
  @control_action.button(root, self.properties)
}
