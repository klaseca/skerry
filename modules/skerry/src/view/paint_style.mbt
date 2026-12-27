///|
pub fn apply_active_control_styles(
  base : @diagnostics.ComputedStyle,
  styles : @style.ControlStyles,
  state : @foundation.ControlState,
  theme~ : @style.Theme,
) -> @diagnostics.ComputedStyle {
  apply_active_states(base, styles, state, (result, patch) => {
    apply_appearance(result, patch, theme~)
  })
}

///|
fn[T] apply_active_states(
  base : T,
  styles : @style.ControlStyles,
  state : @foundation.ControlState,
  apply : (T, @style.Appearance?) -> T,
) -> T {
  let mut result = base
  if state.hovered {
    result = apply(result, styles.hovered)
  }
  if state.focused {
    result = apply(result, styles.focused)
  }
  if state.focus_visible {
    result = apply(result, styles.focus_visible)
  }
  if state.pressed {
    result = apply(result, styles.pressed)
  }
  result
}

///|
pub fn resolve_plain_style(
  layers : ReadOnlyArray[@style.StyleDeclaration],
  state : @foundation.ControlState,
  base : @diagnostics.ComputedStyle,
  theme~ : @style.Theme,
) -> @diagnostics.ComputedStyle {
  let mut result = base
  for declaration in layers {
    for root in declaration.roots {
      result = apply_plain_declaration(result, root, state, theme~)
    }
  }
  result
}

///|
fn apply_plain_declaration(
  base : @diagnostics.ComputedStyle,
  style : @style.BoxStyle,
  state : @foundation.ControlState,
  theme~ : @style.Theme,
) -> @diagnostics.ComputedStyle {
  let result = apply_appearance(base, Some(style.paint), theme~)
  let result = {
    ..result,
    align: override_control_value(result.align, style.text.align),
  }
  if state.disabled {
    apply_appearance(result, style.controls.disabled, theme~)
  } else {
    apply_active_control_styles(result, style.controls, state, theme~)
  }
}

///|
pub fn apply_appearance(
  base : @diagnostics.ComputedStyle,
  appearance : @style.Appearance?,
  theme~ : @style.Theme,
) -> @diagnostics.ComputedStyle {
  guard appearance is Some(appearance) else { base }
  {
    ..base,
    opacity: override_control_value(base.opacity, appearance.opacity),
    background: override_control_value(
      base.background,
      appearance.background.map(value => value.resolve(theme)),
    ),
    color: override_control_value(
      base.color,
      appearance.color.map(value => value.resolve(theme)),
    ),
    radius: override_control_value(base.radius, appearance.radius),
    stroke_color: override_control_value(
      base.stroke_color,
      appearance.stroke_color.map(value => value.resolve(theme)),
    ),
    stroke_width: override_control_value(
      base.stroke_width,
      appearance.stroke_width,
    ),
    outline_color: override_control_value(
      base.outline_color,
      appearance.outline_color.map(value => value.resolve(theme)),
    ),
    outline_width: override_control_value(
      base.outline_width,
      appearance.outline_width,
    ),
    outline_offset: override_control_value(
      base.outline_offset,
      appearance.outline_offset,
    ),
  }
}

///|
fn[T] override_control_value(base : T?, next : T?) -> T? {
  match next {
    Some(_) => next
    None => base
  }
}

///|
// Keep the focus cue inside a self-clipped frame. Ancestor clips still apply.
fn clipped_focus_style(
  style : @diagnostics.ComputedStyle,
  inset : Bool,
) -> @diagnostics.ComputedStyle {
  if inset &&
    style.outline_width is Some(width) &&
    width > 0.0 &&
    style.outline_offset.unwrap_or(0.0) >= 0.0 {
    { ..style, outline_offset: Some(-width), }
  } else {
    style
  }
}

///|
pub fn PaintContext::stroke_appearance(
  self : PaintContext,
  frame : @foundation.Rect,
  radius : Double,
  palette : @diagnostics.ComputedStyle,
) -> Unit {
  if palette.stroke_color is Some(color) &&
    palette.stroke_width is Some(width) &&
    width > 0.0 {
    self.renderer.stroke_rounded_rect(
      RoundedRect(rect=frame, radius~),
      color,
      width,
    )
  }
  let palette = clipped_focus_style(
    palette,
    self.clipped && self.state.focus_visible,
  )
  if palette.outline_color is Some(color) &&
    palette.outline_width is Some(width) &&
    width > 0.0 &&
    width.is_finite() {
    let offset = palette.outline_offset.unwrap_or(0.0)
    // SceneRenderer strokes are centered on the supplied rectangle.
    let outset = offset + width * 0.5
    guard outset.is_finite() else { return }
    let rect = frame.inset(@foundation.Insets::all(-outset))
    guard rect.size.width > 0.0 && rect.size.height > 0.0 else { return }
    self.renderer.stroke_rounded_rect(
      RoundedRect(rect~, radius=(radius + outset).max(0.0)),
      color,
      width,
    )
  }
}
