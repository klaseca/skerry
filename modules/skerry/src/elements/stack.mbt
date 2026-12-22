///|
pub struct Stack {
  priv fragment : Bool
  priv properties : @view.ViewProperties
  priv batches : Children
}

///|
pub fn stack() -> Stack {
  {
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
pub fn Stack::child(self : Stack, item : &@view.Content) -> Stack {
  self.children([item])
}

///|
pub fn Stack::children(self : Stack, items : Array[&@view.Content]) -> Stack {
  { ..self, batches: self.batches.append(items), }
}

///|
pub impl @view.Content for Stack with fn build(self) {
  let children = self.batches.build()
  let view = if self.fragment {
    @raw.fragment(children)
  } else {
    @raw.stack(children)
  }
  self.properties.apply(view)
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
  disabled,
  debug,
  component,
  clip,
  translated,
}

///|
pub extend Stack with @view.Content::{build}
