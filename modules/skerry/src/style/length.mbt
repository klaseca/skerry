///|
/// Sizes in logical pixels or percentages of the parent content box.
/// Percent(100.0) is the full extent. Auto resets an earlier declaration,
/// restoring automatic sizing, an automatic minimum or an unbounded maximum.
#derive(Eq, Debug)
pub(all) enum Length {
  Auto
  Px(Double)
  Percent(Double)
}

///|
trait LengthScalar {
  fn length(Self) -> Length
}

///|
pub impl LengthScalar for Double with fn length(self) {
  Px(self)
}

///|
pub impl LengthScalar for Length with fn length(self) {
  self
}

///|
pub(open) trait LengthValue {
  fn length_binding(Self) -> @reactive.Binding[Length]
}

///|
pub impl LengthValue for Length with fn length_binding(self) {
  @reactive.val(self)
}

///|
pub impl LengthValue for Double with fn length_binding(self) {
  @reactive.val(Px(self))
}

///|
pub impl[T : LengthScalar] LengthValue for @reactive.Signal[T] with fn length_binding(
  self,
) {
  @reactive.bind(() => self.get().length())
}

///|
pub impl[T : LengthScalar] LengthValue for @reactive.Computed[T] with fn length_binding(
  self,
) {
  @reactive.bind(() => self.get().length())
}

///|
pub impl[T : LengthScalar] LengthValue for @reactive.Binding[T] with fn length_binding(
  self,
) {
  match self.constant_value() {
    Some(v) => @reactive.val(v.length())
    None => @reactive.bind(() => self.get().length())
  }
}

///|
fn Length::normalized(self : Length) -> Length {
  match self {
    Auto => Auto
    Px(n) => Px(non_negative_finite(n))
    Percent(n) => Percent(non_negative_finite(n))
  }
}
