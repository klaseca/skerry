///|
pub let radio_token : @style.StyleToken[@style.FlexStyle] = @style.StyleToken(
  "radio",
)

///|
pub let radio_indicator_token : @style.StyleToken[@style.FlexStyle] = @style.StyleToken(
  "radio.indicator",
)

///|
pub let radio_label_token : @style.StyleToken[@style.TextStyle] = @style.StyleToken(
  "radio.label",
)

///|
pub let radio_marker_token : @style.StyleToken[@style.FlexStyle] = @style.StyleToken(
  "radio.marker",
)

///|
struct Radio {
  root : @headless.Radio
  slots : ChoiceSlots
}

///|
let radio_slots : ChoiceSlots = {
  indicator: Slot(
    @headless.Radio::indicator()
    .style(choice_frame.radius(9.0))
    .style_token(radio_indicator_token),
  ),
  marker: Slot(
    @elements.row()
    .style(choice_marker(8.0, 4.0))
    .style_token(radio_marker_token),
  ),
  label: OptionalSlot(),
}

///|
pub fn radio() -> Radio {
  {
    root: @headless.Radio::root()
    .component("Radio")
    .style(choice_root)
    .style_token(radio_token),
    slots: radio_slots,
  }
}

///|
/// Set or replace the label without losing slot customizations.
pub fn Radio::label(self : Radio, label : &@value.StringValue) -> Radio {
  let text = @elements.text(label).style_token(radio_label_token)
  { ..self, slots: { ..self.slots, label: self.slots.label.set(text), }, }
}

///|
/// Apply callbacks in declaration order on each build. The label callback
/// runs only if the final builder has a label, regardless of call order.
pub fn Radio::slots(
  self : Radio,
  indicator? : (@headless.Indicator) -> @headless.Indicator,
  marker? : (@elements.Flex) -> @elements.Flex,
  label? : (@elements.Text) -> @elements.Text,
) -> Radio {
  { ..self, slots: self.slots.update(indicator, marker, label), }
}

///|
pub fn Radio::selected(self : Radio, value : @reactive.Signal[Bool]) -> Radio {
  { ..self, root: self.root.selected(value), }
}

///|
pub impl @elements.FlexStyled for Radio with fn update_style(self, f) {
  { ..self, root: @elements.FlexStyled::update_style(self.root, f), }
}

///|
pub extend Radio with @elements.FlexStyled::{style, style_token}

///|
pub fn Radio::on_change(
  self : Radio,
  f : (@foundation.ChangeEvent[Bool]) -> Unit,
) -> Radio {
  { ..self, root: self.root.on_change(f), }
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
  @view.Element::properties(self.root)
}

///|
pub impl @view.Element for Radio with fn with_properties(self, properties) {
  { ..self, root: @view.Element::with_properties(self.root, properties), }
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
  let indicator = self.slots.indicator.resolve()
  let marker = self.slots.marker.resolve()
  let root = self.root.child(indicator.child(marker))
  match self.slots.label.resolve() {
    Some(label) => root.child(label).build()
    None => root.build()
  }
}
