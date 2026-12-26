///|
let control_surface : @style.BoxStyle = @style.BoxStyle()
  .background(@style.control_surface_token)
  .color(@style.text_token)
  .hovered(@style.Appearance().background(@style.control_hover_token))
  .pressed(@style.Appearance().background(@style.control_pressed_token))
  .disabled(
    @style.Appearance()
    .background(@style.disabled_control_surface_token)
    .color(@style.disabled_text_token),
  )

///|
let choice_surface : @style.BoxStyle = control_surface
  .stroke(@style.border_token)
  .hovered(@style.Appearance().stroke(@style.accent_token))
  .disabled(@style.Appearance().stroke(@style.disabled_border_token))
