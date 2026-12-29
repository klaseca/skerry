///|
priv struct PaintInteraction {
  focus : Int32?
  focus_ring : Int32?
  hover : Int32?
  pointer_press : Int32?
  key_press : Int32?
}

///|
// Store identities and paths, never UiNodes or their callbacks.
priv struct CachedPaintLayer {
  id : Int32
  path : Array[Int32]
}

///|
fn PaintRecording::prepare(
  self : PaintRecording,
  root : UiNode,
  geometry : NodeGeometry,
  interaction : PaintInteraction,
  pointer : @foundation.Point?,
) -> Unit {
  guard self.cache.generation == self.generation else { return }
  let cache = self.cache
  if !(cache.geometry is Some(previous) && physical_equal(previous, geometry)) {
    let entries : Map[Int32, PaintEntry] = Map([])
    let layers = []
    index_paint_tree(
      root,
      geometry,
      None,
      [],
      cache.entries,
      entries,
      Some(layers),
    )
    cache.entries = entries
    cache.geometry = Some(geometry)
    cache.layers = ordered_overlay_layers(layers).map(layer => {
      id: layer.node.id,
      path: layer.path,
    })
  }
  let previous = cache.interaction
  for
    (before, after) in [
      (previous.focus, interaction.focus),
      (previous.focus_ring, interaction.focus_ring),
      (previous.hover, interaction.hover),
      (previous.pointer_press, interaction.pointer_press),
      (previous.key_press, interaction.key_press),
    ] {
    if before != after {
      if before is Some(id) {
        cache.invalidate_interaction(id)
      }
      if after is Some(id) {
        cache.invalidate_interaction(id)
      }
    }
  }
  cache.interaction = interaction
  cache.pointer = pointer
}

///|
fn PaintCache::invalidate_interaction(self : PaintCache, id : Int32) -> Unit {
  // The indicator and its owner share hover and press feedback.
  let part = self.entries.get(id).bind(entry => entry.interaction_part)
  self.invalidate_branch(part.unwrap_or(id))
}

///|
fn PaintRecording::hovered(
  self : PaintRecording,
  root : UiNode,
  geometry : NodeGeometry,
  pointer : @foundation.Point?,
) -> Int32? {
  if self.cache.generation == self.generation &&
    self.cache.geometry is Some(previous) &&
    physical_equal(previous, geometry) &&
    self.cache.pointer == pointer {
    return self.cache.interaction.hover
  }
  match pointer {
    Some(point) =>
      match hit_test_tree(root, geometry, point, []) {
        HitFound(target) if !target.scrollbar => Some(target.node_id)
        _ => None
      }
    None => None
  }
}

///|
fn index_paint_tree(
  node : UiNode,
  geometry : NodeGeometry,
  parent : Int32?,
  path : Array[Int32],
  previous : Map[Int32, PaintEntry],
  entries : Map[Int32, PaintEntry],
  layers : Array[OverlayLayer]?,
) -> Unit {
  entries[node.id] = {
    parent,
    interaction_part: geometry.interaction_part,
    paint: if geometry.clip.is_empty() {
      None
    } else {
      previous.get(node.id).bind(entry => entry.paint)
    },
    block: None,
    revision: 0,
  }
  // Keep indexing decorative paint fragments, but never promote their overlays.
  let layers = if node.is_decorative() { None } else { layers }
  if layers is Some(out) &&
    node.is_overlay() &&
    !node.children.val.is_empty() &&
    !geometry.disabled {
    out.push({ node, geometry, path: path.copy(), })
  }
  for index, child_geometry in geometry.children {
    if node.children.val.get(index) is Some(child) &&
      child.id == child_geometry.id {
      path.push(index)
      index_paint_tree(
        child,
        child_geometry,
        Some(node.id),
        path,
        previous,
        entries,
        layers,
      )
      ignore(path.pop())
    }
  }
}

///|
fn PaintRecording::overlay_layers(
  self : PaintRecording,
  root : UiNode,
  geometry : NodeGeometry,
) -> Array[OverlayLayer] {
  let layers = []
  if self.cache.generation != self.generation {
    collect_overlay_layers(root, geometry, [], layers)
    return ordered_overlay_layers(layers)
  }
  for layer in self.cache.layers {
    if node_at_path(root, layer.path, 0) is Some(node) &&
      node.id == layer.id &&
      geometry_at_path(geometry, layer.path, 0) is Some(geometry) {
      layers.push({ node, geometry, path: layer.path, })
    }
  }
  layers
}
