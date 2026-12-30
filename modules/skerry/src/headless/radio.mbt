///|
struct Radio {
  root : @elements.Flex
  selected : @reactive.Signal[Bool]
  change : ((@foundation.ChangeEvent[Bool]) -> Unit)?
}

///|
/// A focusable row for decorative content. Supply a name for assistive technology.
pub fn Radio::root(selected : @reactive.Signal[Bool]) -> Radio {
  { root: aligned_row, selected, change: None, }
}

///|
pub impl @elements.FlexStyled for Radio with fn update_style(self, f) {
  { ..self, root: @elements.FlexStyled::update_style(self.root, f), }
}

///|
pub extend Radio with @elements.FlexStyled::{style, style_token}

///|
pub impl @view.Parent for Radio with fn children(self, children) {
  { ..self, root: self.root.children(children), }
}

///|
pub extend Radio with @view.Parent::{child, children}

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
  @view.Element::properties(self.root)
}

///|
pub impl @view.Element for Radio with fn with_properties(self, properties) {
  { ..self, root: @view.Element::with_properties(self.root, properties), }
}

///|
pub extend Radio with @view.Element::{
  accessible_name,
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
  self.root.build_with(fn(child, props) {
    @control_action.radio(child, props, self.selected, self.change)
  })
}
