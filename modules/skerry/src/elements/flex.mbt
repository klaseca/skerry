///|
pub struct Flex {
  priv properties : @view.ViewProperties
  priv horizontal : Bool
  priv style : FlexStyle
  priv batches : Children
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
/// Append without mutating earlier versions of this container.
pub fn Flex::child(self : Flex, item : &@view.Content) -> Flex {
  self.children([item])
}

///|
/// Snapshot the batch so later array mutations do not affect this builder.
pub fn Flex::children(self : Flex, items : Array[&@view.Content]) -> Flex {
  { ..self, batches: self.batches.append(items), }
}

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
  disabled,
  debug,
  component,
  clip,
  translated,
}

///|
pub extend Flex with @view.Content::{build}
