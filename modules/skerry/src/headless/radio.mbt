///|
struct Radio {
  root : @elements.Flex
  behavior : @behavior.RadioBehavior?
  change : ((@foundation.ChangeEvent[Bool]) -> Unit)?
}

///|
/// Each build starts unselected unless given a behavior or bound with selected().
/// Passing a behavior shares its state across builds.
/// Activation selects the radio. Activating it again skips on_change.
/// The caller manages mutual exclusion between radios.
/// Provide an accessible name when the children are purely decorative.
pub fn Radio::root(behavior? : @behavior.RadioBehavior) -> Radio {
  { root: aligned_row, behavior, change: None, }
}

///|
/// Bind selection to an external signal. The last selected() call replaces
/// any previous binding, including the behavior passed to root().
pub fn Radio::selected(self : Radio, model : @reactive.Signal[Bool]) -> Radio {
  { ..self, behavior: Some(@behavior.RadioBehavior(selected=model)), }
}

///|
pub impl @elements.FlexStyled for Radio with fn update_style(self, f) {
  { ..self, root: @elements.FlexStyled::update_style(self.root, f), }
}

///|
pub extend Radio with @elements.FlexStyled::{style, style_token}

///|
pub impl @view.Parent for Radio with fn children(self, children) {
  { ..self, root: self.root.children(children), }
}

///|
pub extend Radio with @view.Parent::{child, children}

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
  self.root.build_with(fn(child, props) {
    let behavior = self.behavior.unwrap_or_else(fn() {
      @behavior.RadioBehavior()
    })
    let id = child.node_id()
    let change = self.change
    props
    .apply_interactive(child, editable=true, activate=fn() {
      if behavior.proposal() is Some(next) {
        dispatch_choice_change(id, behavior.selected, next, change)
      }
    })
    .semantics(Radio, selected=behavior.selected)
  })
}
