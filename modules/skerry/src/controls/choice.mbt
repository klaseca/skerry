///|
let choice_surface : @style.BoxStyle = control_surface
  .stroke(@style.border_token)
  .hovered(@style.Appearance().stroke(@style.accent_token))
  .disabled(
    @style.Appearance()
    .background(@style.disabled_control_surface_token)
    .color(@style.disabled_text_token)
    .stroke(@style.disabled_border_token),
  )

///|
let choice_root : @style.FlexStyle = @style.FlexStyle()
  .spacing(8.0)
  .color(@style.text_token)
  .disabled(@style.Appearance().color(@style.disabled_text_token))

///|
let choice_frame : @style.FlexStyle = @style.FlexStyle()
  .surface(choice_surface)
  .max_width(@style.Percent(100.0))
  .max_height(@style.Percent(100.0))
  .width(18.0)
  .height(18.0)
  .shrink(0.0)

///|
fn choice_marker(size : Double, radius : Double) -> @style.FlexStyle {
  @style.FlexStyle()
  .max_width(@style.Percent(100.0))
  .max_height(@style.Percent(100.0))
  .width(size)
  .height(size)
  .radius(radius)
  .background(@style.accent_token)
  .disabled(@style.Appearance().background(@style.disabled_accent_token))
}

///|
// Keep data and behavior on the control. List every slot explicitly in update.
priv struct ChoiceSlots {
  indicator : Slot[@headless.Indicator]
  marker : Slot[@elements.Flex]
  label : OptionalSlot[@elements.Text]
}

///|
fn ChoiceSlots::update(
  parts : ChoiceSlots,
  indicator : ((@headless.Indicator) -> @headless.Indicator)?,
  marker : ((@elements.Flex) -> @elements.Flex)?,
  label : ((@elements.Text) -> @elements.Text)?,
) -> ChoiceSlots {
  {
    indicator: parts.indicator.update(indicator),
    marker: parts.marker.update(marker),
    label: parts.label.update(label),
  }
}
