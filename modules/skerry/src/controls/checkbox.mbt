///|
pub let checkbox_token : @style.StyleToken[@style.FlexStyle] = @style.StyleToken(
  "checkbox",
)

///|
pub let checkbox_indicator_token : @style.StyleToken[@style.FlexStyle] = @style.StyleToken(
  "checkbox.indicator",
)

///|
pub let checkbox_label_token : @style.StyleToken[@style.TextStyle] = @style.StyleToken(
  "checkbox.label",
)

///|
pub let checkbox_marker_token : @style.StyleToken[@style.FlexStyle] = @style.StyleToken(
  "checkbox.marker",
)

///|
struct Checkbox {
  root : @headless.Checkbox
  slots : ChoiceSlots
}

///|
let checkbox_slots : ChoiceSlots = {
  indicator: Slot(
    @headless.Checkbox::indicator()
    .style(choice_frame.radius(4.0))
    .style_token(checkbox_indicator_token),
  ),
  marker: Slot(
    @elements.row()
    .style(choice_marker(10.0, 2.0))
    .style_token(checkbox_marker_token),
  ),
  label: OptionalSlot(),
}

///|
pub fn checkbox() -> Checkbox {
  {
    root: @headless.Checkbox::root()
    .component("Checkbox")
    .style(choice_root)
    .style_token(checkbox_token),
    slots: checkbox_slots,
  }
}

///|
/// Set or replace the label without losing slot customizations.
pub fn Checkbox::label(
  self : Checkbox,
  label : &@value.StringValue,
) -> Checkbox {
  let text = @elements.text(label).style_token(checkbox_label_token)
  { ..self, slots: { ..self.slots, label: self.slots.label.set(text), }, }
}

///|
/// Apply callbacks in declaration order on each build. The label callback
/// runs only if the final builder has a label, regardless of call order.
pub fn Checkbox::slots(
  self : Checkbox,
  indicator? : (@headless.Indicator) -> @headless.Indicator,
  marker? : (@elements.Flex) -> @elements.Flex,
  label? : (@elements.Text) -> @elements.Text,
) -> Checkbox {
  { ..self, slots: self.slots.update(indicator, marker, label), }
}

///|
pub fn Checkbox::checked(
  self : Checkbox,
  value : @reactive.Signal[Bool],
) -> Checkbox {
  { ..self, root: self.root.checked(value), }
}

///|
pub impl @elements.FlexStyled for Checkbox with fn update_style(self, f) {
  { ..self, root: @elements.FlexStyled::update_style(self.root, f), }
}

///|
pub extend Checkbox with @elements.FlexStyled::{style, style_token}

///|
pub fn Checkbox::on_change(
  self : Checkbox,
  f : (@foundation.ChangeEvent[Bool]) -> Unit,
) -> Checkbox {
  { ..self, root: self.root.on_change(f), }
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
  @view.Element::properties(self.root)
}

///|
pub impl @view.Element for Checkbox with fn with_properties(self, properties) {
  { ..self, root: @view.Element::with_properties(self.root, properties), }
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
  let indicator = self.slots.indicator.resolve()
  let marker = self.slots.marker.resolve()
  let root = self.root.child(indicator.child(marker))
  match self.slots.label.resolve() {
    Some(label) => root.child(label).build()
    None => root.build()
  }
}
