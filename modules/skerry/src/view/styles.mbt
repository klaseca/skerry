///|
/// Frozen paint geometry and applied values for a pure diagnostic resolver.
/// Frame is the outer box; content excludes its layout border and padding.
/// Styles are already materialized. Components choose the geometry relevant
/// to their parts without drawing or sampling reactive sources.
pub struct ComputedStyleContext {
  foreground : InheritedText
  frame : @foundation.Rect
  content : @foundation.Rect
  state : @foundation.ControlState
  theme : @style.Theme
  font : @foundation.FontSpec
  styles : ReadOnlyArray[@style.StyleDeclaration]
}

///|
/// Attach a pure diagnostic resolver. It must read only its arguments, without
/// sampling live state or drawing. Snapshots can invoke it independently of paint.
pub fn Painter::with_computed_style(
  self : Painter,
  resolve : (ComputedStyleContext) -> @diagnostics.ComputedStyle,
) -> Painter {
  { ..self, computed_style: Some(resolve), }
}

///|
fn UiNode::snapshot_style(
  self : UiNode,
  geometry : NodeGeometry,
  state : @foundation.ControlState,
  foreground : InheritedText,
) -> @diagnostics.ComputedStyle? {
  guard self.painter.computed_style is Some(resolve) else { return None }
  let result = resolve({
    foreground,
    frame: geometry.frame,
    content: geometry.content,
    state,
    theme: geometry.theme,
    font: geometry.font,
    styles: geometry.styles,
  })
  Some(
    clipped_focus_style(
      { ..result, opacity: geometry.opacity(state), },
      state.focus_visible && self.geometry is Some({ clip_frame: true, .. }),
    ),
  )
}

///|
// The merged style tells us whether any state can affect opacity. Keep the
// original declaration order when resolving the value for a particular state.
fn has_opacity(style : @style.BoxStyle) -> Bool {
  let controls = style.controls
  style.paint.opacity is Some(_) ||
  controls.hovered is Some({ opacity: Some(_), .. }) ||
  controls.focused is Some({ opacity: Some(_), .. }) ||
  controls.focus_visible is Some({ opacity: Some(_), .. }) ||
  controls.pressed is Some({ opacity: Some(_), .. }) ||
  controls.disabled is Some({ opacity: Some(_), .. })
}

///|
fn NodeGeometry::opacity(
  self : NodeGeometry,
  state : @foundation.ControlState,
) -> Double? {
  guard self.has_opacity else { return None }
  fn apply(base : Double?, patch : @style.Appearance?) -> Double? {
    match patch {
      Some(value) => override_control_value(base, value.opacity)
      None => base
    }
  }
  let mut result = None
  for layer in self.styles {
    for root in layer.roots {
      result = override_control_value(result, root.paint.opacity)
      result = if state.disabled {
        apply(result, root.controls.disabled)
      } else {
        apply_active_states(result, root.controls, state, apply)
      }
    }
  }
  result
}

///|
/// Text paint properties inherited from ancestors. Font is resolved during layout.
#derive(Eq, Default)
pub struct InheritedText {
  color : @foundation.Color?
  align : @foundation.TextAlign?
}

///|
fn NodeGeometry::child_text(
  self : NodeGeometry,
  parent : InheritedText,
  state : @foundation.ControlState,
) -> InheritedText {
  let style = resolve_plain_style(
    self.styles,
    state,
    @diagnostics.ComputedStyle(color?=parent.color, align?=parent.align),
    theme=self.theme,
  )
  { color: style.color, align: style.align, }
}
