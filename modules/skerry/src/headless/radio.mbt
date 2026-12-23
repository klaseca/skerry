///|
pub struct Radio {
  priv root : @elements.Flex
  priv selected : @reactive.Signal[Bool]
  priv properties : @view.ViewProperties
  priv name : &@value.StringValue?
  priv change : ((@foundation.ChangeEvent[Bool]) -> Unit)?
}

///|
/// A focusable row for decorative content. Supply a name for assistive technology.
pub fn radio(selected : @reactive.Signal[Bool]) -> Radio {
  {
    root: @elements.row().style(@elements.FlexStyle().align_items(Center)),
    selected,
    change: None,
    properties: Default::default(),
    name: None,
  }
}

///|
pub fn Radio::style(self : Radio, style : @elements.FlexStyle) -> Radio {
  { ..self, root: self.root.style(style), }
}

///|
pub fn Radio::child(self : Radio, child : &@view.Content) -> Radio {
  { ..self, root: self.root.child(child), }
}

///|
pub fn Radio::children(self : Radio, children : Array[&@view.Content]) -> Radio {
  { ..self, root: self.root.children(children), }
}

///|
pub fn Radio::accessible_name(
  self : Radio,
  name : &@value.StringValue,
) -> Radio {
  { ..self, name: Some(name), }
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
  let root = self.root.build()
  @control_action.radio(
    root,
    self.properties,
    self.selected,
    self.change,
    name?=self.name,
  )
}
