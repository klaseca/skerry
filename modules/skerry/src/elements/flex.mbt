///|
pub struct Flex {
  priv disabled : &@value.BoolValue?
  priv horizontal : Bool
  priv style : FlexStyle
  priv batches : Children
}

///|
pub fn row() -> Flex {
  {
    disabled: None,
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
pub fn Flex::disabled(self : Flex, value : &@value.BoolValue) -> Flex {
  { ..self, disabled: Some(value), }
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
  if self.horizontal {
    @raw.row(children, style=self.style, disabled?=self.disabled)
  } else {
    @raw.column(children, style=self.style, disabled?=self.disabled)
  }
}

///|
pub extend Flex with @view.Content::{build}
