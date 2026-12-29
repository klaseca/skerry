///|
/// A positioning reference shared by an anchor and a surface in the same layer.
/// Allocate one per build. The reference follows keyed replacements.
struct OverlayAnchor {
  id : @reactive.Signal[Int32?]
}

///|
pub fn OverlayAnchor::OverlayAnchor() -> OverlayAnchor {
  { id: @reactive.signal(None), }
}

///|
pub fn OverlayAnchor::attach(self : OverlayAnchor, view : View) -> View {
  let id = view.node.id
  // Keyed replacements build before their predecessors are disposed.
  @reactive.after_update(fn() {
    guard self.id.peek() is None else { abort("Duplicate overlay anchor") }
    self.id.set(Some(id))
    @reactive.on_cleanup(fn() { self.id.set(None) })
  })
  overlay_anchor(view)
}

///|
priv enum AnchorSource {
  Fixed(Int32)
  Linked(OverlayAnchor)
}

///|
fn AnchorSource::id(self : AnchorSource) -> Int32? {
  match self {
    Fixed(id) => Some(id)
    Linked(anchor) => anchor.id.peek()
  }
}
