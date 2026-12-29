///|
struct Popup {
  frame : @elements.Flex
}

///|
struct PopupAnchor {
  frame : @elements.Flex
}

///|
struct PopupContent {
  frame : @elements.Flex
}

///|
priv struct PopupScope {
  anchor : @view.OverlayAnchor
  mut surface : (Int32, @reactive.Signal[Bool])?
}

///|
fn PopupScope::toggle(self : PopupScope) -> Unit {
  guard self.surface is Some((id, open)) else { return }
  let next = !open.peek()
  ignore(@view.dispatch_change(id, next, None, fn() { open.set(next) }))
}

///|
let popup_key : @reactive.Context[PopupScope?] = @reactive.Context(None)

///|
fn popup_scope() -> PopupScope {
  guard popup_key.get() is Some(scope) else {
    abort("Popup part requires a popup root")
  }
  scope
}

///|
/// Provides one trigger and one content declaration per mounted popup.
pub fn Popup::root() -> Popup {
  { frame: @elements.column(), }
}

///|
pub fn Popup::trigger() -> PopupAnchor {
  { frame: @elements.row(), }
}

///|
/// Declares the floating subtree without occupying space in the root.
pub fn Popup::content() -> PopupContent {
  { frame: @elements.column(), }
}

///|
pub impl @view.Parent for Popup with fn children(self, children) {
  { frame: self.frame.children(children), }
}

///|
pub extend Popup with @view.Parent::{child, children}

///|
pub impl @elements.FlexStyled for Popup with fn update_style(self, f) {
  { frame: @elements.FlexStyled::update_style(self.frame, f), }
}

///|
pub extend Popup with @elements.FlexStyled::{style, style_token}

///|
pub impl @view.Element for Popup with fn properties(self) {
  @view.Element::properties(self.frame)
}

///|
pub impl @view.Element for Popup with fn with_properties(self, props) {
  { frame: @view.Element::with_properties(self.frame, props), }
}

///|
pub extend Popup with @view.Element::{
  accessible_name,
  disabled,
  debug,
  clip,
  translated,
  component,
}

///|
pub impl @view.Content for Popup with fn build(self) {
  let scope : PopupScope = { anchor: @view.OverlayAnchor(), surface: None, }
  @reactive.provide([popup_key.provide(Some(scope))], fn() {
    self.frame.build()
  })
}

///|
pub extend Popup with @view.Content::{build}

///|
pub impl @view.Content for PopupAnchor with fn build(self) {
  let scope = popup_scope()
  let props = @view.Element::properties(self.frame)
  let child = @view.Element::with_properties(self.frame, Default::default()).build()
  @reactive.on_cleanup(fn() {
    if scope.surface is Some((_, open)) {
      open.set(false)
    }
  })
  scope.anchor.attach(
    props
    .apply_interactive(child, activate=fn() { scope.toggle() })
    .semantics(Button),
  )
}

///|
pub impl @view.Content for PopupContent with fn build(self) {
  let scope = popup_scope()
  let open = @reactive.signal(false)
  let surface = @view.popup_surface(scope.anchor, open~, self.frame)
  let id = surface.node_id_at_path([]).unwrap()
  @reactive.after_update(fn() {
    guard scope.surface is None else { abort("Duplicate popup content") }
    scope.surface = Some((id, open))
    @reactive.on_cleanup(fn() { scope.surface = None })
  })
  surface
}

///|
pub impl @view.Parent for PopupAnchor with fn children(self, children) {
  { frame: self.frame.children(children), }
}

///|
pub extend PopupAnchor with @view.Parent::{child, children}

///|
pub impl @elements.FlexStyled for PopupAnchor with fn update_style(self, f) {
  { frame: @elements.FlexStyled::update_style(self.frame, f), }
}

///|
pub extend PopupAnchor with @elements.FlexStyled::{style, style_token}

///|
pub impl @view.Element for PopupAnchor with fn properties(self) {
  @view.Element::properties(self.frame)
}

///|
pub impl @view.Element for PopupAnchor with fn with_properties(self, props) {
  { frame: @view.Element::with_properties(self.frame, props), }
}

///|
pub extend PopupAnchor with @view.Element::{
  accessible_name,
  disabled,
  debug,
  clip,
  translated,
  component,
}

///|
pub impl @view.Parent for PopupContent with fn children(self, children) {
  { frame: self.frame.children(children), }
}

///|
pub extend PopupContent with @view.Parent::{child, children}

///|
pub impl @elements.FlexStyled for PopupContent with fn update_style(self, f) {
  { frame: @elements.FlexStyled::update_style(self.frame, f), }
}

///|
pub extend PopupContent with @elements.FlexStyled::{style, style_token}

///|
pub impl @view.Element for PopupContent with fn properties(self) {
  @view.Element::properties(self.frame)
}

///|
pub impl @view.Element for PopupContent with fn with_properties(self, props) {
  { frame: @view.Element::with_properties(self.frame, props), }
}

///|
pub extend PopupContent with @view.Element::{
  accessible_name,
  disabled,
  debug,
  clip,
  translated,
  component,
}
