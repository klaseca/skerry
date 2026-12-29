///|
/// A positioning reference shared by an anchor and a surface in the same layer.
/// Allocate one per build. The reference follows keyed replacements.
struct OverlayAnchor {
  id : Ref[Int32?]
}

///|
pub fn OverlayAnchor::OverlayAnchor() -> OverlayAnchor {
  { id: Ref(None), }
}

///|
pub fn OverlayAnchor::attach(self : OverlayAnchor, view : View) -> View {
  let id = view.node.id
  // Keyed replacements build before their predecessors are disposed.
  @reactive.after_update(fn() {
    guard self.id.val is None else { abort("Duplicate overlay anchor") }
    self.id.val = Some(id)
    @reactive.on_cleanup(fn() { self.id.val = None })
  })
  overlay_anchor(view)
}
