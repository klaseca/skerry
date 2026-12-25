///|
/// A persistent frame around decorative content. Size the frame with style.
struct Indicator {
  role : @view.SemanticRole
  always_visible : Bool
  root : @elements.Flex
}

///|
fn indicator(role : @view.SemanticRole) -> Indicator {
  {
    role,
    always_visible: false,
    root: @elements.row().style(
      @elements.FlexStyle().align_items(Center).justify_content(Center),
    ),
  }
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
pub fn Indicator::style(
  self : Indicator,
  style : @elements.FlexStyle,
) -> Indicator {
  { ..self, root: self.root.style(style), }
}

///|
pub fn Indicator::child(self : Indicator, child : &@view.Content) -> Indicator {
  { ..self, root: self.root.child(child), }
}

///|
pub fn Indicator::children(
  self : Indicator,
  children : Array[&@view.Content],
) -> Indicator {
  { ..self, root: self.root.children(children), }
}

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
