///|
pub struct Stack {
  priv fragment : Bool
  priv disabled : &@value.BoolValue?
  priv batches : Children
}

///|
pub fn stack() -> Stack {
  { fragment: false, disabled: None, batches: Children(@list.List([])), }
}

///|
pub fn fragment() -> Stack {
  { ..stack(), fragment: true, }
}

///|
pub fn Stack::disabled(self : Stack, value : &@value.BoolValue) -> Stack {
  { ..self, disabled: Some(value), }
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
  if self.fragment {
    @raw.fragment(children, disabled?=self.disabled)
  } else {
    @raw.stack(children, disabled?=self.disabled)
  }
}

///|
pub extend Stack with @view.Content::{build}
