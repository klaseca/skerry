///|
struct Checkbox {
  label : &@value.StringValue
  model : @reactive.Signal[Bool]?
  styles : @style.StyleLayers[CheckboxStyle]
  properties : @view.ViewProperties
  change : ((@foundation.ChangeEvent[Bool]) -> Unit)?
}

///|
/// Each build owns a fresh local signal unless a model is supplied.
pub fn checkbox() -> Checkbox {
  {
    label: "",
    model: None,
    styles: @style.StyleLayers(),
    properties: Default::default(),
    change: None,
  }
}

///|
pub fn Checkbox::label(
  self : Checkbox,
  label : &@value.StringValue,
) -> Checkbox {
  { ..self, label, }
}

///|
pub fn Checkbox::checked(
  self : Checkbox,
  value : @reactive.Signal[Bool],
) -> Checkbox {
  { ..self, model: Some(value), }
}

///|
pub fn Checkbox::style(self : Checkbox, value : CheckboxStyle) -> Checkbox {
  { ..self, styles: self.styles.style(value), }
}

///|
pub fn Checkbox::style_token(
  self : Checkbox,
  token : @style.StyleToken[CheckboxStyle],
) -> Checkbox {
  { ..self, styles: self.styles.style_token(token), }
}

///|
pub fn Checkbox::on_change(
  self : Checkbox,
  f : (@foundation.ChangeEvent[Bool]) -> Unit,
) -> Checkbox {
  { ..self, change: Some(f), }
}

///|
pub impl @view.Interactive for Checkbox

///|
pub extend Checkbox with @view.Interactive::{
  on_click,
  on_focus,
  on_blur,
  on_key_down,
  on_text_input,
  on_pointer_down,
  on_pointer_move,
  on_pointer_up,
  on_pointer_cancel,
  on_hover,
}

///|
pub impl @view.Element for Checkbox with fn properties(self) {
  self.properties
}

///|
pub impl @view.Element for Checkbox with fn with_properties(self, properties) {
  { ..self, properties, }
}

///|
pub extend Checkbox with @view.Element::{
  accessible_name,
  disabled,
  debug,
  component,
  clip,
  translated,
}

///|
pub extend Checkbox with @view.Content::{build}

///|
pub impl @view.Content for Checkbox with fn build(self) {
  let model = self.model.unwrap_or_else(fn() { @reactive.signal(false) })
  let child = checkbox_leaf(self.label, self.styles.as_style())
  @control_action.checkbox(child, self.properties, model, self.change)
}

///|
fn checkbox_leaf(
  label : &@value.StringValue,
  style : CheckboxStyle,
) -> @view.View {
  choice_leaf(
    label,
    style,
    component_name="Checkbox",
    painter=checkbox_painter,
    fn(layers) {
      let resolved = resolved_checkbox_style(layers)
      (resolved.indicator, resolved.gap)
    },
  )
}

///|
fn checkbox_painter(text : @view.TextContent) -> @view.Painter {
  choice_painter(
    text,
    fn(frame, state, theme, font, layers) {
      resolve_choice_style(frame, state, theme, font, layers, radius=4.0, fn(
        layer,
      ) {
        let style : CheckboxStyle? = layer.get()
        style.map(s => ChoiceStyleParts::{
          surface: s.frame,
          indicator: s.indicator,
          label: s.label,
          marker_color: s.marker_color,
          gap: s.gap,
        })
      })
    },
    fn(context, frame, palette) {
      let marker = frame.inset(@foundation.Insets::all(4.0))
      context.fill_box(
        marker,
        palette.marker_color.unwrap(),
        palette.radius.unwrap() * 0.5,
      )
    },
  )
}
