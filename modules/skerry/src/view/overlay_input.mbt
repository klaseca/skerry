///|
// Paths are relative to the containing layer. Validate the endpoint on each
// lookup because keyed moves can change indices without remounting a node.
fn OverlaySpec::anchor_enabled(self : OverlaySpec, root : UiNode) -> Bool {
  guard self.trigger.id() is Some(trigger_id) else { return false }
  let mut node = root
  let mut enabled = !node.blocks_input(node.is_disabled())
  for i in self.anchor_path {
    guard node.children.val.get(i) is Some(child) && !child.is_overlay() else {
      break
    }
    node = child
    enabled = enabled && !node.blocks_input(node.is_disabled())
  }
  if node.id == trigger_id {
    return enabled && node.is_anchor()
  }
  guard path_for_node_id(root, trigger_id, [], layer_only=true) is Some(path) else {
    return false
  }
  self.anchor_path = path
  self.anchor_enabled(root)
}

///|
fn UiNode::enter_input(
  layer : UiNode,
  node : UiNode,
  include_closed~ : Bool = false,
) -> UiNode? {
  guard !node.blocks_input(node.is_disabled()) else { return None }
  guard node.geometry is Some({ overlay: Some(spec), .. }) &&
    node.id != layer.id &&
    (include_closed || !node.children.val.is_empty()) else {
    return Some(layer)
  }
  if spec.anchor_enabled(layer) {
    Some(node)
  } else {
    None
  }
}
