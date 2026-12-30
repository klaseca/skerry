///|
// Store reusable descriptions. Only resolve runs user callbacks.
priv struct Slot[T] {
  part : T
  transform : ((T) -> T)?
}

///|
fn[T] Slot::Slot(part : T) -> Slot[T] {
  { part, transform: None, }
}

///|
fn[T] compose_slot_updates(
  previous : ((T) -> T)?,
  next : ((T) -> T)?,
) -> ((T) -> T)? {
  match (previous, next) {
    (_, None) => previous
    (None, _) => next
    (Some(first), Some(second)) => Some(x => second(first(x)))
  }
}

///|
fn[T] Slot::update(self : Slot[T], next : ((T) -> T)?) -> Slot[T] {
  { ..self, transform: compose_slot_updates(self.transform, next), }
}

///|
fn[T] Slot::resolve(self : Slot[T]) -> T {
  match self.transform {
    Some(f) => f(self.part)
    None => self.part
  }
}

///|
// Replacing or omitting the part preserves all registered transformations.
priv struct OptionalSlot[T] {
  part : T?
  transform : ((T) -> T)?
}

///|
fn[T] OptionalSlot::OptionalSlot() -> OptionalSlot[T] {
  { part: None, transform: None, }
}

///|
fn[T] OptionalSlot::set(self : OptionalSlot[T], part : T) -> OptionalSlot[T] {
  { ..self, part: Some(part), }
}

///|
fn[T] OptionalSlot::update(
  self : OptionalSlot[T],
  next : ((T) -> T)?,
) -> OptionalSlot[T] {
  { ..self, transform: compose_slot_updates(self.transform, next), }
}

///|
fn[T] OptionalSlot::resolve(self : OptionalSlot[T]) -> T? {
  match self.transform {
    Some(f) => self.part.map(f)
    None => self.part
  }
}
