///|
struct Flex {
  properties : @view.ViewProperties
  horizontal : Bool
  styles : @style.StyleLayers[FlexStyle]
  batches : Children
}

///|
pub fn row() -> Flex {
  {
    properties: Default::default(),
    horizontal: true,
    styles: @style.StyleLayers(),
    batches: Children(@list.List([])),
  }
}

///|
pub fn column() -> Flex {
  { ..row(), horizontal: false, }
}

///|
pub impl FlexStyled for Flex with fn update_style(self, f) {
  { ..self, styles: f(self.styles), }
}

///|
pub extend Flex with FlexStyled::{style, style_token}

///|
/// Snapshot the batch so later array mutations do not affect this builder.
pub impl @view.Parent for Flex with fn children(self, items) {
  { ..self, batches: self.batches.append(items), }
}

///|
pub extend Flex with @view.Parent::{child, children}

///|
pub impl @view.Content for Flex with fn build(self) {
  let children = self.batches.build()
  self.properties.apply(
    @view.container(
      children,
      component_name=if self.horizontal { "Row" } else { "Column" },
      layout=Flex(if self.horizontal { Horizontal } else { Vertical }),
      style=self.styles.as_style(),
    ),
  )
}

///|
pub impl @view.Element for Flex with fn properties(self) {
  self.properties
}

///|
pub impl @view.Element for Flex with fn with_properties(self, properties) {
  { ..self, properties, }
}

///|
pub extend Flex with @view.Element::{
  accessible_name,
  disabled,
  debug,
  component,
  clip,
  translated,
}

///|
pub extend Flex with @view.Content::{build}
