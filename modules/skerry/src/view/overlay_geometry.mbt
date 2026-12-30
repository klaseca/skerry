///|
// Only visit branches containing triggers. Overlay children are measured
// separately, so a nested layer cannot supply a width to its parent.
fn collect_anchor_widths(
  node : UiNode,
  tree : StyleTree,
  layout : @crater_core.Layout,
  widths : Map[Int32, Double],
) -> Unit {
  if node.is_anchor() {
    widths[node.id] = layout.width
  }
  for index, branch in tree.children {
    if branch.has_anchors &&
      node.children.val.get(index) is Some(child) &&
      !child.is_overlay() &&
      layout.children.get(index) is Some(child_layout) {
      collect_anchor_widths(child, branch, child_layout, widths)
    }
  }
}

///|
fn LayoutState::layout_overlays(
  self : LayoutState,
  node : UiNode,
  style_tree : StyleTree,
  layout : @crater_core.Layout,
  parent_styles : StyleContext,
  viewport : @foundation.Size,
  widths~ : Map[Int32, Double]? = None,
) -> @crater_core.Layout {
  let layout = if node.geometry is Some({ overlay: Some(spec), .. }) &&
    !node.children.val.is_empty() {
    let anchor_width = widths
      .bind(index => spec.trigger.id().bind(id => index.get(id)))
      .unwrap_or(0.0)
    let crater = node.crater_content(self.text_layout_system, parent_styles)
    let crater = spec.policy.layout(crater, viewport, anchor_width)
    let measurements = LayoutMeasurements()
    let crater = collect_measurements(crater, measurements)
    self.compute_measured_layout(crater, viewport, measurements)
  } else {
    layout
  }
  let styles = node.style_context(parent_styles)
  let widths = if widths is None || node.is_overlay() {
    let index = Map([])
    if style_tree.has_anchors {
      collect_anchor_widths(node, style_tree, layout, index)
    }
    index
  } else {
    widths.unwrap()
  }
  let children = layout.children.mapi(fn(index, child_layout) {
    match node.children.val.get(index) {
      Some(child) if style_tree.children.get(index) is Some(branch) &&
        branch.has_overlays =>
        self.layout_overlays(
          child,
          branch,
          child_layout,
          styles,
          viewport,
          widths=Some(widths),
        )
      _ => child_layout
    }
  })
  { ..layout, children, }
}

///|
priv struct OverlayLayer {
  node : UiNode
  geometry : NodeGeometry
  path : Array[Int32]
}

///|
fn collect_overlay_layers(
  node : UiNode,
  geometry : NodeGeometry,
  path : Array[Int32],
  result : Array[OverlayLayer],
) -> Unit {
  guard geometry.has_overlays && !node.is_decorative() else { return }
  if node.is_overlay() && !node.children.val.is_empty() && !geometry.disabled {
    result.push({ node, geometry, path: path.copy(), })
  }
  for index, child_geometry in geometry.children {
    if child_geometry.has_overlays &&
      node.children.val.get(index) is Some(child) &&
      child.id == child_geometry.id {
      path.push(index)
      collect_overlay_layers(child, child_geometry, path, result)
      ignore(path.pop())
    }
  }
}

///|
fn hit_test_tree(
  node : UiNode,
  geometry : NodeGeometry,
  point : @foundation.Point,
  path : Array[Int32],
  for_scroll~ : Bool = false,
) -> HitTestResult {
  let layers = []
  collect_overlay_layers(node, geometry, path, layers)
  let layers = ordered_overlay_layers(layers)
  for index in (layers.length() - 1)>=..0 {
    let layer = layers[index]
    match
      hit_test_node(layer.node, layer.geometry, point, layer.path, for_scroll~) {
      HitMiss =>
        if layer.node.geometry is Some({ overlay: Some(spec), .. }) &&
          spec.behavior().pointer == BlockOutside {
          return HitBlocked
        }
      hit => return hit
    }
  }
  hit_test_node(node, geometry, point, path, for_scroll~)
}

///|
/// A popup includes its anchor and visible content. A modal includes only the
/// surface content: its trigger and backdrop are outside. Uses shared paint/input
/// geometry so hosts can apply the layer's dismissal policy to outside presses.
pub fn LayoutState::overlay_contains(
  self : LayoutState,
  view : View,
  target : OverlayTarget,
  point : @foundation.Point,
  size~ : @foundation.Size,
) -> Bool {
  let mut geometry = self.input_geometry(view, size)
  let mut node = view.node
  let mut layer = node
  let mut layer_geometry = geometry
  // The anchor path starts at the containing layer, even for nested popups.
  for index in target.path {
    if node.is_overlay() {
      layer = node
      layer_geometry = geometry
    }
    guard node.children.val.get(index) is Some(child) &&
      geometry.children.get(index) is Some(projected) &&
      child.id == projected.id else {
      return false
    }
    node = child
    geometry = projected
  }
  guard node.id == target.node_id &&
    !geometry.disabled &&
    node.children.val.get(0) is Some(content) &&
    content.id == target.content_id &&
    node.geometry is Some({ overlay: Some(spec), .. }) &&
    spec.trigger.id() == Some(target.trigger_id) &&
    spec.anchor_enabled(layer) else {
    return false
  }
  let trigger = geometry_at_path(layer_geometry, spec.anchor_path, 0)
  spec.policy.contains(geometry, trigger, point)
}

///|
fn overlay_geometry_contains(
  geometry : NodeGeometry,
  point : @foundation.Point,
) -> Bool {
  clip_contains(geometry.clip, point) &&
  (
    clip_contains(geometry.frame, point) ||
    geometry.children.any(child => overlay_geometry_contains(child, point))
  )
}
