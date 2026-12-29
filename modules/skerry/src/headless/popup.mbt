///|
struct Popup {
  frame : @elements.Flex
  model : @reactive.Signal[Bool]?
  change : ((@foundation.ChangeEvent[Bool]) -> Unit)?
}

///|
struct PopupTrigger {
  frame : @elements.Flex
}

///|
struct PopupContent {
  frame : @elements.Flex
  placement : @view.PopupPlacement?
  gap : Double?
  focus : Bool?
  match_anchor_width : Bool?
}

///|
priv struct PopupScope {
  anchor : @view.OverlayAnchor
  model : @reactive.Signal[Bool]
  external : Bool
  change : ((@foundation.ChangeEvent[Bool]) -> Unit)?
  mut surface : Int32?
}

///|
fn PopupScope::request(self : PopupScope, next : Bool) -> Unit {
  guard self.surface is Some(id) && self.model.peek() != next else { return }
  ignore(
    @view.dispatch_change(
      id,
      next,
      self.change,
      fn() { self.model.set(next) },
      is_current=fn() { self.surface == Some(id) && self.model.peek() != next },
    ),
  )
}

///|
fn PopupScope::reset_local(self : PopupScope) -> Unit {
  if !self.external {
    self.model.set(false)
  }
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
  { frame: @elements.column(), model: None, change: None, }
}

///|
pub fn Popup::open(self : Popup, model : @reactive.Signal[Bool]) -> Popup {
  { ..self, model: Some(model), }
}

///|
pub fn Popup::on_change(
  self : Popup,
  f : (@foundation.ChangeEvent[Bool]) -> Unit,
) -> Popup {
  { ..self, change: Some(f), }
}

///|
pub fn Popup::trigger() -> PopupTrigger {
  { frame: @elements.row(), }
}

///|
/// Declares the floating subtree without occupying space in the root.
pub fn Popup::content() -> PopupContent {
  {
    frame: @elements.column(),
    placement: None,
    gap: None,
    focus: None,
    match_anchor_width: None,
  }
}

///|
pub fn PopupContent::placement(
  self : PopupContent,
  value : @view.PopupPlacement,
) -> PopupContent {
  { ..self, placement: Some(value), }
}

///|
/// Distance between the anchor and the floating surface, before viewport clamping.
pub fn PopupContent::gap(self : PopupContent, value : Double) -> PopupContent {
  { ..self, gap: Some(value), }
}

///|
/// Move focus into the panel on opening and cycle Tab within it.
pub fn PopupContent::focus(self : PopupContent, value : Bool) -> PopupContent {
  { ..self, focus: Some(value), }
}

///|
/// Size the floating surface to the anchor, limited by the viewport.
pub fn PopupContent::match_anchor_width(
  self : PopupContent,
  value : Bool,
) -> PopupContent {
  { ..self, match_anchor_width: Some(value), }
}

///|
pub impl @view.Parent for Popup with fn children(self, children) {
  { ..self, frame: self.frame.children(children), }
}

///|
pub extend Popup with @view.Parent::{child, children}

///|
pub impl @elements.FlexStyled for Popup with fn update_style(self, f) {
  { ..self, frame: @elements.FlexStyled::update_style(self.frame, f), }
}

///|
pub extend Popup with @elements.FlexStyled::{style, style_token}

///|
pub impl @view.Element for Popup with fn properties(self) {
  @view.Element::properties(self.frame)
}

///|
pub impl @view.Element for Popup with fn with_properties(self, props) {
  { ..self, frame: @view.Element::with_properties(self.frame, props), }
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
  let scope : PopupScope = {
    anchor: @view.OverlayAnchor(),
    surface: None,
    model: self.model.unwrap_or_else(fn() { @reactive.signal(false) }),
    external: self.model is Some(_),
    change: self.change.map(@reactive.scoped_handler),
  }
  @reactive.provide([popup_key.provide(Some(scope))], fn() {
    self.frame.build()
  })
}

///|
pub extend Popup with @view.Content::{build}

///|
pub impl @view.Content for PopupTrigger with fn build(self) {
  let scope = popup_scope()
  let props = @view.Element::properties(self.frame)
  let child = @view.Element::with_properties(self.frame, Default::default()).build()
  let trigger = scope.anchor.attach(
    props
    .apply_interactive(child, activate=fn() {
      scope.request(!scope.model.peek())
    })
    .semantics(Button),
  )
  @reactive.on_cleanup(fn() { scope.reset_local() })
  trigger
}

///|
pub impl @view.Interactive for PopupTrigger

///|
pub extend PopupTrigger with @view.Interactive::{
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
pub impl @view.Content for PopupContent with fn build(self) {
  let scope = popup_scope()
  let (disabled, inner) = @view.Element::properties(self.frame).split_disabled()
  let body = @view.Element::with_properties(self.frame, inner)
  let surface = @view.popup_surface(
    scope.anchor,
    disabled?,
    visible=fn() { scope.model.get() },
    on_dismiss=fn() { scope.request(false) },
    placement?=self.placement,
    gap?=self.gap,
    focus?=self.focus,
    match_anchor_width?=self.match_anchor_width,
    fn() { body.build() },
  )
  let id = surface.node_id_at_path([]).unwrap()
  @reactive.after_update(fn() {
    guard scope.surface is None else { abort("Duplicate popup content") }
    scope.surface = Some(id)
    @reactive.on_cleanup(fn() {
      scope.surface = None
      scope.reset_local()
    })
  })
  surface
}

///|
pub impl @view.Parent for PopupTrigger with fn children(self, children) {
  { frame: self.frame.children(children), }
}

///|
pub extend PopupTrigger with @view.Parent::{child, children}

///|
pub impl @elements.FlexStyled for PopupTrigger with fn update_style(self, f) {
  { frame: @elements.FlexStyled::update_style(self.frame, f), }
}

///|
pub extend PopupTrigger with @elements.FlexStyled::{style, style_token}

///|
pub impl @view.Element for PopupTrigger with fn properties(self) {
  @view.Element::properties(self.frame)
}

///|
pub impl @view.Element for PopupTrigger with fn with_properties(self, props) {
  { frame: @view.Element::with_properties(self.frame, props), }
}

///|
pub extend PopupTrigger with @view.Element::{
  accessible_name,
  disabled,
  debug,
  clip,
  translated,
  component,
}

///|
pub impl @view.Parent for PopupContent with fn children(self, children) {
  { ..self, frame: self.frame.children(children), }
}

///|
pub extend PopupContent with @view.Parent::{child, children}

///|
pub impl @elements.FlexStyled for PopupContent with fn update_style(self, f) {
  { ..self, frame: @elements.FlexStyled::update_style(self.frame, f), }
}

///|
pub extend PopupContent with @elements.FlexStyled::{style, style_token}

///|
pub impl @view.Element for PopupContent with fn properties(self) {
  @view.Element::properties(self.frame)
}

///|
pub impl @view.Element for PopupContent with fn with_properties(self, props) {
  { ..self, frame: @view.Element::with_properties(self.frame, props), }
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
