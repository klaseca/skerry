///|
/// Theme rules for the button container, applied before local styles.
pub let button_token : @style.StyleToken[@elements.FlexStyle] = @style.StyleToken(
  "button",
)

///|
/// Theme rules for the text inside a button.
pub let button_label_token : @style.StyleToken[@elements.TextStyle] = @style.StyleToken(
  "button.label",
)

///|
let button_surface : @elements.FlexStyle = @elements.FlexStyle()
  .surface(control_surface)
  .disabled(@style.Appearance().opacity(0.45))
  .min_width(0.0)
  .padding(@foundation.Insets::symmetric(horizontal=12.0, vertical=8.0))
  .radius(6.0)
  .align(TextCenter)

///|
let button_label : @elements.TextStyle = @elements.TextStyle()
  .grow(1.0)
  .min_width(0.0)

///|
/// The required label also supplies the accessible name unless overridden.
/// The label and disabled state accept constants or reactive values.
///
/// ```mbt check
/// test {
///   let blocked = @reactive.signal(false)
///   let fixed = @controls.button("Unavailable").disabled(true).build()
///   let direct = @controls.button("Save").disabled(blocked)
///   let derived = @controls.button("Save").disabled(
///     @reactive.bind(() => blocked.get()),
///   )
///   assert_false(fixed.is_enabled_path([]))
///   ignore(direct)
///   ignore(derived)
/// }
/// ```
pub fn button(label : &@value.StringValue) -> @headless.Button {
  @headless.Button::root()
  .component("Button")
  .style(button_surface)
  .style_token(button_token)
  .child(
    @elements.text(label).style(button_label).style_token(button_label_token),
  )
}
