///|
/// A persistent frame around decorative content. Size the frame with style.
struct Indicator {
  role : @view.SemanticRole
  always_visible : Bool
  root : @elements.Flex
  render : ((@elements.Flex) -> &@view.Content)?
}

///|
fn indicator(role : @view.SemanticRole) -> Indicator {
  { role, always_visible: false, root: centered_row, render: None, }
}

///|
/// A switch track shares the checkbox's focus styling and always paints its thumb.
pub fn Checkbox::track() -> Indicator {
  { role: Checkbox, always_visible: true, root: @elements.row(), render: None, }
}

///|
/// Children paint only while the enclosing radio is selected.
pub fn Radio::indicator() -> Indicator {
  indicator(Radio)
}

///|
/// Customize the final frame while preserving the indicator's role and visibility.
/// The callback receives the styled frame with its children on each build.
pub fn Indicator::render(
  self : Indicator,
  render : (@elements.Flex) -> &@view.Content,
) -> Indicator {
  { ..self, render: Some(render), }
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
  let frame = match self.render {
    Some(render) => render(self.root).build()
    None => self.root.build()
  }
  frame.selection_indicator(self.role, always_visible=self.always_visible)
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
