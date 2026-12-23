///|
// Projection-local. Only the owner retains the chosen ID in its geometry.
priv struct FocusScope {
  owner : Int32
  role : SemanticRole
  mut target : Int32?
}

///|
fn UiNode::focus_scope(
  self : UiNode,
  parent : FocusScope?,
  disabled : Bool,
  frame : @foundation.Rect,
  clip : @foundation.Rect,
) -> FocusScope? {
  guard !disabled && !clip.is_empty() else { return None }
  if self.visual_selection is Some(selection) && !self.children.val.is_empty() {
    return Some({ owner: self.id, role: selection.role, target: None, })
  }
  guard parent is Some(scope) &&
    scope.target is None &&
    self.semantics is None &&
    !self.is_overlay() else {
    return None
  }
  if self.indicator_for is Some(part) {
    if part.role == scope.role && !frame.intersect(clip).is_empty() {
      scope.target = Some(self.id)
    }
    return None
  }
  parent
}
