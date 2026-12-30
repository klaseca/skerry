///|
/// A radio model that can be shared by multiple controls.
pub struct RadioBehavior {
  selected : @reactive.Signal[Bool]
}

///|
pub fn RadioBehavior::RadioBehavior(
  selected~ : @reactive.Signal[Bool] = @reactive.signal(false),
) -> RadioBehavior {
  { selected, }
}

///|
/// Activating a selected radio produces no change event.
pub fn RadioBehavior::proposal(self : RadioBehavior) -> Bool? {
  if self.selected.peek() {
    None
  } else {
    Some(true)
  }
}
