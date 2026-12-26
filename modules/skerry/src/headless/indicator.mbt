///|
/// A persistent frame around decorative content. Size the frame with style.
struct Indicator {
  role : @view.SemanticRole
  always_visible : Bool
  root : @elements.Flex
}

///|
fn indicator(role : @view.SemanticRole) -> Indicator {
  { role, always_visible: false, root: centered_row, }
}

///|
/// Children paint only while the enclosing checkbox is checked.
pub fn checkbox_indicator() -> Indicator {
  indicator(Checkbox)
}

///|
/// A switch track shares the checkbox's focus styling and always paints its thumb.
pub fn checkbox_track() -> Indicator {
  { role: Checkbox, always_visible: true, root: @elements.row(), }
}

///|
/// Children paint only while the enclosing radio is selected.
pub fn radio_indicator() -> Indicator {
  indicator(Radio)
}

///|
pub impl @elements.FlexStyled for Indicator with fn update_style(self, f) {
  { ..self, root: @elements.FlexStyled::update_style(self.root, f), }
}

///|
pub extend Indicator with @elements.FlexStyled::{style, style_token}

///|
pub impl @view.Parent for Indicator with fn children(self, children) {
  { ..self, root: self.root.children(children), }
}

///|
pub extend Indicator with @view.Parent::{child, children}

///|
pub impl @view.Content for Indicator with fn build(self) {
  self.root
  .build()
  .selection_indicator(self.role, always_visible=self.always_visible)
}

///|
pub extend Indicator with @view.Content::{build}

///|
pub impl @view.Element for Indicator with fn properties(self) {
  @view.Element::properties(self.root)
}

///|
pub impl @view.Element for Indicator with fn with_properties(self, properties) {
  { ..self, root: @view.Element::with_properties(self.root, properties), }
}

///|
pub extend Indicator with @view.Element::{
  accessible_name,
  disabled,
  debug,
  component,
  clip,
  translated,
}
