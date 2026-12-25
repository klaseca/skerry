///|
struct Flex {
  properties : @view.ViewProperties
  horizontal : Bool
  style : FlexStyle
  batches : Children
}

///|
pub fn row() -> Flex {
  {
    properties: Default::default(),
    horizontal: true,
    style: FlexStyle(),
    batches: Children(@list.List([])),
  }
}

///|
pub fn column() -> Flex {
  { ..row(), horizontal: false, }
}

///|
pub fn Flex::style(self : Flex, style : FlexStyle) -> Flex {
  { ..self, style: self.style.merge(style), }
}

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
  let view = if self.horizontal {
    @raw.row(children, style=self.style)
  } else {
    @raw.column(children, style=self.style)
  }
  self.properties.apply(view)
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
