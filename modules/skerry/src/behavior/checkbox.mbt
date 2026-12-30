///|
/// A checkbox model that can be shared by multiple controls.
pub struct CheckboxBehavior {
  checked : @reactive.Signal[Bool]
}

///|
pub fn CheckboxBehavior::CheckboxBehavior(
  checked~ : @reactive.Signal[Bool] = @reactive.signal(false),
) -> CheckboxBehavior {
  { checked, }
}

///|
/// Propose the next value without changing the model or subscribing to it.
pub fn CheckboxBehavior::proposal(self : CheckboxBehavior) -> Bool {
  !self.checked.peek()
}
