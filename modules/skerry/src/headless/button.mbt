///|
pub struct Button {
  priv child : &@view.Content
  priv name : &@value.StringValue?
  priv events : @view.Interaction
}

///|
/// Decorate one non-interactive child. Provide an accessible name for
/// icons and compositions. Text leaves can reuse their applied labels.
pub fn button(child : &@view.Content) -> Button {
  { child, name: None, events: Default::default(), }
}

///|
pub fn Button::accessible_name(
  self : Button,
  value : &@value.StringValue,
) -> Button {
  { ..self, name: Some(value), }
}

///|
pub impl @view.Interactive for Button with fn interaction(self) {
  self.events
}

///|
pub impl @view.Interactive for Button with fn configure(self, events) {
  { ..self, events, }
}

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
  disabled,
  on_hover,
}

///|
pub extend Button with @view.Content::{build}

///|
pub impl @view.Content for Button with fn build(self) {
  let can_activate = self.events.on_click is Some(_)
  self.events
  .apply(self.child, handle_key_down=fn(event) {
    match event.key {
      KeySpace | KeyEnter if event.repeat && can_activate => KeyHandled
      _ => KeyIgnored
    }
  })
  .semantics(Button, accessible_name?=self.name)
}
