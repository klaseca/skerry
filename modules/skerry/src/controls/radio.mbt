///|
struct Radio {
  label : &@value.StringValue
  model : @reactive.Signal[Bool]?
  styles : @style.StyleLayers[RadioStyle]
  properties : @view.ViewProperties
  change : ((@foundation.ChangeEvent[Bool]) -> Unit)?
}

///|
/// Each build owns a fresh local signal unless a model is supplied.
pub fn radio() -> Radio {
  {
    label: "",
    model: None,
    styles: @style.StyleLayers(),
    properties: Default::default(),
    change: None,
  }
}

///|
pub fn Radio::label(self : Radio, label : &@value.StringValue) -> Radio {
  { ..self, label, }
}

///|
pub fn Radio::selected(self : Radio, value : @reactive.Signal[Bool]) -> Radio {
  { ..self, model: Some(value), }
}

///|
pub fn Radio::style(self : Radio, value : RadioStyle) -> Radio {
  { ..self, styles: self.styles.style(value), }
}

///|
pub fn Radio::style_token(
  self : Radio,
  token : @style.StyleToken[RadioStyle],
) -> Radio {
  { ..self, styles: self.styles.style_token(token), }
}

///|
pub fn Radio::on_change(
  self : Radio,
  f : (@foundation.ChangeEvent[Bool]) -> Unit,
) -> Radio {
  { ..self, change: Some(f), }
}

///|
pub impl @view.Interactive for Radio

///|
pub extend Radio with @view.Interactive::{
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
pub impl @view.Element for Radio with fn properties(self) {
  self.properties
}

///|
pub impl @view.Element for Radio with fn with_properties(self, properties) {
  { ..self, properties, }
}

///|
pub extend Radio with @view.Element::{
  accessible_name,
  disabled,
  debug,
  component,
  clip,
  translated,
}

///|
pub extend Radio with @view.Content::{build}

///|
pub impl @view.Content for Radio with fn build(self) {
  let model = self.model.unwrap_or_else(fn() { @reactive.signal(false) })
  let child = radio_indicator(self.label, self.styles.as_style())
  @control_action.radio(child, self.properties, model, self.change)
}

///|
fn radio_indicator(
  label : &@value.StringValue,
  style : RadioStyle,
) -> @view.View {
  choice_leaf(label, style, component_name="Radio", painter=radio_painter, fn(
    layers,
  ) {
    let resolved = resolved_radio_style(layers)
    (resolved.indicator, resolved.gap)
  })
}

///|
fn radio_painter(text : @view.TextContent) -> @view.Painter {
  choice_painter(
    text,
    fn(frame, state, theme, font, layers) {
      let result = resolve_choice_style(
        frame,
        state,
        theme,
        font,
        layers,
        radius=9.0,
        fn(layer) {
          let style : RadioStyle? = layer.get()
          style.map(s => ChoiceStyleParts::{
            surface: s.frame,
            indicator: s.indicator,
            label: s.label,
            marker_color: s.marker_color,
            gap: s.gap,
          })
        },
      )
      let size = result.indicator_size.unwrap()
      { ..result, radius: Some(size.width.min(size.height) * 0.5), }
    },
    fn(context, frame, palette) {
      let marker = frame.inset(@foundation.Insets::all(5.0))
      context.fill_box(
        marker,
        palette.marker_color.unwrap(),
        marker.size.width.min(marker.size.height) * 0.5,
      )
    },
  )
}
