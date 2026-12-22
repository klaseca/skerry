///|
pub struct Button {
  priv label : &@value.StringValue
  priv style : ButtonStyle?
  priv properties : @view.ViewProperties
}

///|
/// Create a button description. Building it allocates a fresh text leaf.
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
pub fn button(label : &@value.StringValue) -> Button {
  { label, style: None, properties: Default::default(), }
}

///|
/// Merge local declarations in call order, keeping unspecified fields.
pub fn Button::style(self : Button, value : ButtonStyle) -> Button {
  let style = match self.style {
    Some(base) => base.merge(value)
    None => value
  }
  { ..self, style: Some(style), }
}

///|
pub impl @view.Interactive for Button

///|
pub extend Button with @view.Interactive::{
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
pub impl @view.Element for Button with fn properties(self) {
  self.properties
}

///|
pub impl @view.Element for Button with fn with_properties(self, properties) {
  { ..self, properties, }
}

///|
pub extend Button with @view.Element::{
  disabled,
  debug,
  component,
  clip,
  translated,
}

///|
pub extend Button with @view.Content::{build}

///|
pub impl @view.Content for Button with fn build(self) {
  let label = @view.TextContent(self.label)
  let child = @view.element(
    component_name="Button",
    style=self.style.unwrap_or(ButtonStyle()),
    padding=button_padding,
    measure=fn(context) {
      @view.text_measure(label.get(), context.font, context.text_layout_system)
    },
    painter=button_painter(label),
    reactivity=@view.Reactivity().with_text(label),
  )

  @view.Element::with_properties(@headless.button(child), self.properties).build()
}
