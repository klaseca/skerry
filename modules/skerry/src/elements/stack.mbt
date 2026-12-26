///|
struct Stack {
  styles : @style.StyleLayers[@style.BoxStyle]
  fragment : Bool
  properties : @view.ViewProperties
  batches : Children
}

///|
pub fn stack() -> Stack {
  {
    styles: @style.StyleLayers(),
    fragment: false,
    properties: Default::default(),
    batches: Children(@list.List([])),
  }
}

///|
pub fn fragment() -> Stack {
  { ..stack(), fragment: true, }
}

///|
pub impl BoxStyled for Stack with fn update_style(self, f) {
  { ..self, styles: f(self.styles), }
}

///|
pub extend Stack with BoxStyled::{style, style_token}

///|
pub impl @view.Parent for Stack with fn children(self, items) {
  { ..self, batches: self.batches.append(items), }
}

///|
pub extend Stack with @view.Parent::{child, children}

///|
pub impl @view.Content for Stack with fn build(self) {
  let children = self.batches.build()
  self.properties.apply(
    @view.container(
      children,
      component_name=if self.fragment { "Fragment" } else { "Stack" },
      layout=Stack,
      style=self.styles.as_style(),
    ),
  )
}

///|
pub impl @view.Element for Stack with fn properties(self) {
  self.properties
}

///|
pub impl @view.Element for Stack with fn with_properties(self, properties) {
  { ..self, properties, }
}

///|
pub extend Stack with @view.Element::{
  accessible_name,
  disabled,
  debug,
  component,
  clip,
  translated,
}

///|
pub extend Stack with @view.Content::{build}
