///|
struct Button {
  root : @elements.Flex
  properties : @view.ViewProperties
}

///|
/// A focusable row for decorative content. Supply a name for assistive technology.
pub fn Button::root() -> Button {
  { root: centered_row, properties: Default::default(), }
}

///|
pub impl @elements.FlexStyled for Button with fn update_style(self, f) {
  { ..self, root: @elements.FlexStyled::update_style(self.root, f), }
}

///|
pub extend Button with @elements.FlexStyled::{style, style_token}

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
