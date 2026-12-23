///|
// List rows and selector fields reserve trailing space for their indicator.
fn list_item_measure(
  text : String,
  font : @foundation.FontSpec,
  system : @text.TextLayoutSystem,
) -> @view.Measure {
  let measure = @view.text_measure(text, font, system)
  fn(width, height) {
    let size = measure((width - 24.0).max(0.0), height)
    {
      ..size,
      min_width: size.min_width + 24.0,
      max_width: size.max_width + 24.0,
    }
  }
}

///|
fn resolve_list_item_style(
  state : @foundation.ControlState,
  theme : @style.Theme,
  font : @foundation.FontSpec,
  layers : ReadOnlyArray[@style.StyleDeclaration],
  selected : Bool,
) -> @diagnostics.ComputedStyle {
  let mut result = control_defaults(
    // Pointer hover and keyboard focus share background feedback.
    {
      ..state,
      hovered: state.hovered || (state.focused && !selected),
      focus_visible: false,
    },
    @diagnostics.ComputedStyle(
      font~,
      color=theme.resolve(@style.text_token),
      background=theme.resolve(
        if selected {
          @style.selection_token
        } else {
          @style.control_surface_token
        },
      ),
      radius=4.0,
      align=TextStart,
    ),
    theme,
  )
  for layer in layers {
    let style : @typed.ButtonStyle? = layer.get()
    result = match style {
      Some(style) =>
        apply_control_style(result, style.surface, style.label, state, theme)
      None =>
        apply_control_style(
          result,
          layer.layout,
          @elements.TextStyle(),
          state,
          theme,
        )
    }
  }
  result
}
