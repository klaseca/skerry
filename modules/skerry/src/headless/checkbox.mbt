///|
struct Checkbox {
  root : @elements.Flex
  behavior : @behavior.CheckboxBehavior?
  change : ((@foundation.ChangeEvent[Bool]) -> Unit)?
}

///|
/// Each build owns an initially unchecked checkbox. Pass a behavior to share
/// its state across builds, or use checked() to bind an external signal.
pub fn Checkbox::root(behavior? : @behavior.CheckboxBehavior) -> Checkbox {
  { root: aligned_row, behavior, change: None, }
}

///|
/// Bind this checkbox to an external signal. The last checked() call replaces
/// any previous binding, including the behavior passed to root().
pub fn Checkbox::checked(
  self : Checkbox,
  model : @reactive.Signal[Bool],
) -> Checkbox {
  { ..self, behavior: Some(@behavior.CheckboxBehavior(checked=model)), }
}

///|
/// A decorative frame whose children follow the state of the enclosing root.
pub fn Checkbox::indicator() -> Indicator {
  indicator(Checkbox)
}

///|
pub impl @elements.FlexStyled for Checkbox with fn update_style(self, f) {
  { ..self, root: @elements.FlexStyled::update_style(self.root, f), }
}

///|
pub extend Checkbox with @elements.FlexStyled::{style, style_token}

///|
pub impl @view.Parent for Checkbox with fn children(self, children) {
  { ..self, root: self.root.children(children), }
}

///|
pub extend Checkbox with @view.Parent::{child, children}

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
  self.root.build_with(fn(child, props) {
    let behavior = self.behavior.unwrap_or_else(fn() {
      @behavior.CheckboxBehavior()
    })
    let id = child.node_id()
    let change = self.change
    props
    .apply_interactive(child, editable=true, activate=fn() {
      dispatch_choice_change(id, behavior.checked, behavior.proposal(), change)
    })
    .semantics(Checkbox, checked=behavior.checked)
  })
}
