///|
// FIXME: Remove this file once Crater includes percentage-height items in
// intrinsic flex sizing. See crater-issue/intrinsic-percentage-height.
fn needs_intrinsic_height(
  parent : @crater_node.Node,
  child : @crater_node.Node,
) -> Bool {
  child.style.height is Percent(_) &&
  parent.style.display is Flex &&
  parent.style.height is Auto &&
  !(child.style.position is Absolute)
}

///|
// Measure unresolved percentages as auto without changing the cached tree.
fn intrinsic_height_tree(node : @crater_node.Node) -> @crater_node.Node {
  let mut children = node.children
  for i, child in node.children {
    // Descendants must see the temporary auto height as their own basis.
    let basis = if needs_intrinsic_height(node, child) {
      with_node_style(child, { ..child.style, height: Auto, })
    } else {
      child
    }
    let next = intrinsic_height_tree(basis)
    if !physical_equal(child, next) {
      if physical_equal(children, node.children) {
        children = node.children.copy()
      }
      children[i] = next
    }
  }
  if physical_equal(children, node.children) {
    node
  } else {
    with_node_style(node, node.style, children~)
  }
}

///|
// Reflow only the contents of an already allocated parent. Running the outer
// flex algorithm again would redistribute fractional growth among siblings.
fn LayoutState::resolve_percentage_heights(
  self : LayoutState,
  original : @crater_node.Node,
  prepared : @crater_node.Node,
  frame : @crater_core.Layout,
  adjustments : Map[Int32, LayoutAdjustment],
) -> @crater_core.Layout {
  if physical_equal(original.children, prepared.children) {
    return frame
  }
  let mut children = prepared.children
  for i, child in original.children {
    if needs_intrinsic_height(prepared, child) {
      if physical_equal(children, prepared.children) {
        children = prepared.children.copy()
      }
      children[i] = with_node_style(prepared.children[i], child.style)
    }
  }
  let layout = if physical_equal(children, prepared.children) {
    frame
  } else {
    let size = @foundation.Size(width=frame.width, height=frame.height)
    let root = with_node_style(
      original,
      force_size(original.style, size),
      children~,
    )
    let resolved = self.reflow(root, size, adjustments)
    { ..resolved, x: frame.x, y: frame.y, margin: frame.margin, }
  }
  // These layout arrays belong to this computation and are not yet cached.
  for i, child in layout.children {
    if i < original.children.length() {
      layout.children[i] = self.resolve_percentage_heights(
        original.children[i],
        prepared.children[i],
        child,
        adjustments,
      )
    }
  }
  layout
}
