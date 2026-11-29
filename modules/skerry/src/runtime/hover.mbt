///|
fn UiRoot::update_hover_targets(
  self : UiRoot,
  next : Array[@view.HoverTarget],
) -> Unit {
  let previous = self.hover_targets
  self.hover_targets = next
  for index in (previous.length() - 1)>=..0 {
    let target = previous[index]
    guard !self.disposed else { return }
    if !next.any(other => other.node_id == target.node_id) &&
      self.view.path_for_node_id(target.node_id) is Some(_) {
      (target.on_change)(false)
    }
  }
  for target in next {
    guard !self.disposed else { return }
    if !previous.any(other => other.node_id == target.node_id) &&
      self.hover_targets.any(other => other.node_id == target.node_id) &&
      self.view.path_for_node_id(target.node_id) is Some(path) &&
      self.view.is_enabled_path(path) {
      (target.on_change)(true)
    }
  }
}
