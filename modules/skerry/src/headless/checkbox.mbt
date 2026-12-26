///|
struct Checkbox {
  root : @elements.Flex
  checked : @reactive.Signal[Bool]
  properties : @view.ViewProperties
  change : ((@foundation.ChangeEvent[Bool]) -> Unit)?
}

///|
/// A focusable row for decorative content. Supply a name for assistive technology.
pub fn Checkbox::root(checked : @reactive.Signal[Bool]) -> Checkbox {
  { root: aligned_row, checked, change: None, properties: Default::default(), }
}

///|
/// A decorative frame whose children follow the state of the enclosing root.
pub fn Checkbox::indicator() -> Indicator {
  indicator(Checkbox)
}

///|
pub impl @elements.FlexStyled for Checkbox with fn update_style(self, f) {
  { ..self, root: @elements.FlexStyled::update_style(self.root, f), }
}

///|
pub extend Checkbox with @elements.FlexStyled::{style, style_token}

///|
pub impl @view.Parent for Checkbox with fn children(self, children) {
  { ..self, root: self.root.children(children), }
}

///|
pub extend Checkbox with @view.Parent::{child, children}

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
  accessible_name,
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
  @control_action.checkbox(root, self.properties, self.checked, self.change)
}
