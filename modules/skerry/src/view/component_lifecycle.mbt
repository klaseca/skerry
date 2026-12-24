///|
struct MountContext {
  mark_layout_dirty : () -> Unit
  on_layout_change : ((Int32) -> Unit)?
  on_paint_change : ((Int32) -> Unit)?
  mark_paint_dirty : () -> Unit
  on_node_detach : (Int32) -> Unit
  on_theme_change : (Int32, @style.Theme?) -> Unit
  on_disabled_change : (Int32) -> Unit
  can_change : (Int32) -> Bool
  request_focus : (Int32) -> Bool
  clock : () -> Double
  post_delayed : (Int32, () -> Unit) -> () -> Unit
  style_sheet : @style.StyleSheet?
  style_theme : @environment.ThemeProvider?
  geometry_revision : Ref[Int32]
}

///|
struct Reactivity {
  mount : (MountContext) -> () -> Unit
  manages_children : Bool
  text_value : TextContent?
  image_value : ImageContent?
}

///|
/// Subscriptions for one leaf instance. Return a disposer that releases them.
/// Create local component state normally and capture it in these callbacks.
pub fn Reactivity::Reactivity(
  mount~ : (MountContext) -> () -> Unit = fn(_) { fn() { () } },
) -> Reactivity {
  { ..empty_reactivity(), mount, }
}

///|
/// Track paint state without invalidating layout. The initial run stays idle.
pub fn Reactivity::paint(track : () -> Unit) -> Reactivity {
  paint_reactivity(track)
}

///|
pub fn MountContext::invalidate_layout(self : MountContext) -> Unit {
  (self.mark_layout_dirty)()
}

///|
pub fn MountContext::invalidate_paint(self : MountContext) -> Unit {
  (self.mark_paint_dirty)()
}

///|
/// Focus a live, enabled element and reveal it in its scroll viewport.
/// Returns false if the host cannot focus the requested node.
pub fn MountContext::request_focus(
  self : MountContext,
  node_id : Int32,
) -> Bool {
  (self.request_focus)(node_id)
}

///|
/// Monotonic milliseconds supplied by the host. Reading time schedules no work.
pub fn MountContext::now(self : MountContext) -> Double {
  (self.clock)()
}

///|
/// Schedule one action on the host UI thread and return its cancellation.
/// UiRoot uses its monotonic clock and posting scope. Return the cancellation
/// from Reactivity.mount (or call it on cleanup) to end component-owned work.
/// A bare View host must supply post_delayed to enable timed behavior.
///
/// ```mbt nocheck
/// Reactivity(mount=fn(host) {
///   host.post_delayed(500, fn() { host.invalidate_paint() })
/// })
/// ```
pub fn MountContext::post_delayed(
  self : MountContext,
  delay_ms : Int32,
  action : () -> Unit,
) -> () -> Unit {
  (self.post_delayed)(delay_ms, action)
}

///|
pub fn PaintContext::with_font(
  self : PaintContext,
  font : @foundation.FontSpec,
) -> PaintContext {
  { ..self, font, }
}
