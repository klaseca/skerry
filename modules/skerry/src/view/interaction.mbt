///|
/// Shared configuration for interactive components. Setters return a copy.
/// Repeating a setter replaces the previous callback.
#derive(Default)
priv struct Interaction {
  on_click : (() -> Unit)?
  on_focus : (() -> Unit)?
  on_blur : (() -> Unit)?
  on_key_down : ((@foundation.KeyEvent) -> Unit)?
  on_text_input : ((String) -> Unit)?
  on_pointer_down : ((@foundation.PointerEvent) -> Unit)?
  on_pointer_move : ((@foundation.PointerEvent) -> Unit)?
  on_pointer_up : ((@foundation.PointerEvent) -> Unit)?
  on_pointer_cancel : (() -> Unit)?
  on_hover : ((Bool) -> Unit)?
}

///|
pub(open) trait Interactive: Element {
  fn on_click(Self, () -> Unit) -> Self = _
  fn on_focus(Self, () -> Unit) -> Self = _
  fn on_blur(Self, () -> Unit) -> Self = _
  fn on_key_down(Self, (@foundation.KeyEvent) -> Unit) -> Self = _
  fn on_text_input(Self, (String) -> Unit) -> Self = _
  fn on_pointer_down(Self, (@foundation.PointerEvent) -> Unit) -> Self = _
  fn on_pointer_move(Self, (@foundation.PointerEvent) -> Unit) -> Self = _
  fn on_pointer_up(Self, (@foundation.PointerEvent) -> Unit) -> Self = _
  fn on_pointer_cancel(Self, () -> Unit) -> Self = _
  fn on_hover(Self, (Bool) -> Unit) -> Self = _
}

///|
fn[T : Element] interaction(target : T) -> Interaction {
  target.properties().interaction()
}

///|
fn[T : Element] configure(target : T, events : Interaction) -> T {
  target.with_properties({ ..target.properties(), events: Some(events), })
}

///|
impl Interactive with fn on_click(self, value) {
  configure(self, { ..interaction(self), on_click: Some(value), })
}

///|
impl Interactive with fn on_focus(self, value) {
  configure(self, { ..interaction(self), on_focus: Some(value), })
}

///|
impl Interactive with fn on_blur(self, value) {
  configure(self, { ..interaction(self), on_blur: Some(value), })
}

///|
impl Interactive with fn on_key_down(self, value) {
  configure(self, { ..interaction(self), on_key_down: Some(value), })
}

///|
impl Interactive with fn on_text_input(self, value) {
  configure(self, { ..interaction(self), on_text_input: Some(value), })
}

///|
impl Interactive with fn on_pointer_down(self, value) {
  configure(self, { ..interaction(self), on_pointer_down: Some(value), })
}

///|
impl Interactive with fn on_pointer_move(self, value) {
  configure(self, { ..interaction(self), on_pointer_move: Some(value), })
}

///|
impl Interactive with fn on_pointer_up(self, value) {
  configure(self, { ..interaction(self), on_pointer_up: Some(value), })
}

///|
impl Interactive with fn on_pointer_cancel(self, value) {
  configure(self, { ..interaction(self), on_pointer_cancel: Some(value), })
}

///|
impl Interactive with fn on_hover(self, value) {
  configure(self, { ..interaction(self), on_hover: Some(value), })
}

///|
/// Attach the configured observers and action to a focusable child.
/// The optional key handler can consume input before click activation.
pub fn ViewProperties::apply_interactive(
  properties : ViewProperties,
  child : &Content,
  editable~ : Bool = false,
  activate? : () -> Unit,
  handle_key_down? : (@foundation.KeyEvent) -> KeyHandling,
) -> View {
  let self = properties.interaction()
  let click = chain_action(activate, self.on_click)
  let handler = match (handle_key_down, click) {
    (None, Some(_)) => Some(ignore_activation_repeat)
    (Some(handle), Some(_)) =>
      Some(fn(event) {
        match handle(event) {
          KeyIgnored => ignore_activation_repeat(event)
          handled => handled
        }
      })
    (_, None) => handle_key_down
  }
  let result = interactive(
    child,
    editable~,
    on_click?=click,
    on_focus?=self.on_focus,
    on_blur?=self.on_blur,
    on_key_down?=self.on_key_down,
    on_text_input?=self.on_text_input,
    on_pointer_down?=self.on_pointer_down,
    on_pointer_move?=self.on_pointer_move,
    on_pointer_up?=self.on_pointer_up,
    on_pointer_cancel?=self.on_pointer_cancel,
    handle_key_down?=handler,
  )
  properties.apply_properties(
    match self.on_hover {
      Some(handler) => result.on_hover(handler)
      None => result
    },
  )
}

///|
fn ignore_activation_repeat(event : @foundation.KeyEvent) -> KeyHandling {
  match event.key {
    KeyEnter | KeySpace if event.repeat => KeyHandled
    _ => KeyIgnored
  }
}
