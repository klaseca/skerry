///|
/// Shared configuration for interactive components. Setters return a copy.
/// Repeating a setter replaces the previous callback.
#derive(Default)
pub struct Interaction {
  on_click : (() -> Unit)?
  on_focus : (() -> Unit)?
  on_blur : (() -> Unit)?
  on_key_down : ((@foundation.KeyEvent) -> Unit)?
  on_text_input : ((String) -> Unit)?
  on_pointer_down : ((@foundation.PointerEvent) -> Unit)?
  on_pointer_move : ((@foundation.PointerEvent) -> Unit)?
  on_pointer_up : ((@foundation.PointerEvent) -> Unit)?
  on_pointer_cancel : (() -> Unit)?
  disabled : &@value.BoolValue?
  on_hover : ((Bool) -> Unit)?
}

///|
pub(open) trait Interactive {
  fn interaction(Self) -> Interaction
  fn configure(Self, Interaction) -> Self
  fn on_click(Self, () -> Unit) -> Self = _
  fn on_focus(Self, () -> Unit) -> Self = _
  fn on_blur(Self, () -> Unit) -> Self = _
  fn on_key_down(Self, (@foundation.KeyEvent) -> Unit) -> Self = _
  fn on_text_input(Self, (String) -> Unit) -> Self = _
  fn on_pointer_down(Self, (@foundation.PointerEvent) -> Unit) -> Self = _
  fn on_pointer_move(Self, (@foundation.PointerEvent) -> Unit) -> Self = _
  fn on_pointer_up(Self, (@foundation.PointerEvent) -> Unit) -> Self = _
  fn on_pointer_cancel(Self, () -> Unit) -> Self = _
  fn disabled(Self, &@value.BoolValue) -> Self = _
  fn on_hover(Self, (Bool) -> Unit) -> Self = _
}

///|
impl Interactive with fn on_click(self, value) {
  self.configure({ ..self.interaction(), on_click: Some(value), })
}

///|
impl Interactive with fn on_focus(self, value) {
  self.configure({ ..self.interaction(), on_focus: Some(value), })
}

///|
impl Interactive with fn on_blur(self, value) {
  self.configure({ ..self.interaction(), on_blur: Some(value), })
}

///|
impl Interactive with fn on_key_down(self, value) {
  self.configure({ ..self.interaction(), on_key_down: Some(value), })
}

///|
impl Interactive with fn on_text_input(self, value) {
  self.configure({ ..self.interaction(), on_text_input: Some(value), })
}

///|
impl Interactive with fn on_pointer_down(self, value) {
  self.configure({ ..self.interaction(), on_pointer_down: Some(value), })
}

///|
impl Interactive with fn on_pointer_move(self, value) {
  self.configure({ ..self.interaction(), on_pointer_move: Some(value), })
}

///|
impl Interactive with fn on_pointer_up(self, value) {
  self.configure({ ..self.interaction(), on_pointer_up: Some(value), })
}

///|
impl Interactive with fn on_pointer_cancel(self, value) {
  self.configure({ ..self.interaction(), on_pointer_cancel: Some(value), })
}

///|
impl Interactive with fn disabled(self, value) {
  self.configure({ ..self.interaction(), disabled: Some(value), })
}

///|
impl Interactive with fn on_hover(self, value) {
  self.configure({ ..self.interaction(), on_hover: Some(value), })
}

///|
/// Attach the configured observers and action to a focusable child.
/// The optional key handler can consume input before click activation.
pub fn Interaction::apply(
  self : Interaction,
  child : &Content,
  handle_key_down? : (@foundation.KeyEvent) -> KeyHandling,
) -> View {
  let result = interactive(
    child,
    on_click?=self.on_click,
    on_focus?=self.on_focus,
    on_blur?=self.on_blur,
    on_key_down?=self.on_key_down,
    on_text_input?=self.on_text_input,
    on_pointer_down?=self.on_pointer_down,
    on_pointer_move?=self.on_pointer_move,
    on_pointer_up?=self.on_pointer_up,
    on_pointer_cancel?=self.on_pointer_cancel,
    disabled?=self.disabled,
    handle_key_down?,
  )
  match self.on_hover {
    Some(handler) => result.on_hover(handler)
    None => result
  }
}
