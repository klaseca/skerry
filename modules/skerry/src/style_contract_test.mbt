///|
// StyleSpec supplies patching, equality and debugging; Default is the neutral patch.
fn[T : @style.StyleSpec + Default] assert_patch(
  base : T,
  patch : T,
  expected : T,
) -> Unit raise {
  let empty : T = Default::default()
  assert_eq(@style.StyleSpec::merge(empty, base), base)
  assert_eq(@style.StyleSpec::merge(base, empty), base)
  assert_eq(@style.StyleSpec::merge(base, patch), expected)
}

///|
test "all built-in styles share the generic patch contract" {
  let surface = @style.BoxStyle()
    .padding(@foundation.Insets::all(9.0))
    .width(120.0)
  let font = @foundation.FontSpec::default().size(22.0)
  let label = @elements.TextStyle().font(font)
  assert_patch(surface, @style.BoxStyle().radius(0.0), surface.radius(0.0))
  assert_patch(
    @elements.FlexStyle().surface(surface).spacing(8.0).align_items(Center),
    @elements.FlexStyle().spacing(0.0),
    @elements.FlexStyle().surface(surface).spacing(0.0).align_items(Center),
  )
  assert_patch(
    label,
    @elements.TextStyle().color(@style.accent_token),
    label.color(@style.accent_token),
  )
  assert_patch(
    @controls.ButtonStyle().surface(surface).label(label),
    @controls.ButtonStyle().surface(@style.BoxStyle().radius(0.0)),
    @controls.ButtonStyle().surface(surface.radius(0.0)).label(label),
  )
  assert_patch(
    @controls.TextInputStyle().surface(surface).text(label),
    @controls.TextInputStyle().placeholder(@elements.TextStyle().font(font)),
    @controls.TextInputStyle()
    .surface(surface)
    .text(label)
    .placeholder(@elements.TextStyle().font(font)),
  )
  assert_patch(
    @controls.CheckboxStyle().frame(surface).label(label).gap(8.0),
    @controls.CheckboxStyle().gap(0.0),
    @controls.CheckboxStyle().frame(surface).label(label).gap(0.0),
  )
  assert_patch(
    @controls.RadioStyle().frame(surface).label(label).gap(8.0),
    @controls.RadioStyle().gap(0.0),
    @controls.RadioStyle().frame(surface).label(label).gap(0.0),
  )
}
