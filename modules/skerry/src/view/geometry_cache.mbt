///|
// The mount shares one revision cell across its live descendants. Only inputs
// retained in NodeGeometry advance it: applied styles, disabled, scroll and
// tree attachment. Painter state, hover, focus and caret ticks leave it intact.
// A key retains no UiNode, application producer or reactive owner.
priv struct GeometryKey {
  root_id : Int32
  layout : @crater_core.Layout
  revision : Ref[Int32]
  version : Int32
}

///|
fn GeometryKey::matches(
  self : GeometryKey,
  view : View,
  layout : @crater_core.Layout,
) -> Bool {
  view.node.lifecycle.phase is Mounted &&
  self.root_id == view.node.id &&
  physical_equal(self.layout, layout) &&
  view.node.lifecycle.geometry_revision is Some(revision) &&
  physical_equal(self.revision, revision) &&
  self.version == revision.val
}

///|
fn LayoutState::invalidate_geometry(self : LayoutState) -> Unit {
  self.geometry = None
  self.geometry_key = None
  self.paint_cache.geometry = None
  self.paint_cache.layers = []
  self.clear_painted_state()
}

///|
fn LayoutState::project_geometry(
  self : LayoutState,
  view : View,
  layout : @crater_core.Layout,
  size : @foundation.Size,
  styles : StyleContext,
) -> NodeGeometry {
  if self.geometry_key is Some(key) &&
    key.matches(view, layout) &&
    styles.theme == self.theme &&
    styles.themes == self.theme_overrides &&
    self.geometry is Some(geometry) {
    return geometry
  }
  let generation = self.generation
  let paint_generation = self.paint_cache.generation
  let key = view.node.lifecycle.geometry_revision.map(revision => {
    root_id: view.node.id,
    layout,
    revision,
    version: revision.val,
  })
  let previous = self.geometry
  self.geometry = None
  self.geometry_key = None
  self.paint_cache.geometry = None
  self.paint_cache.layers = []
  let viewport = @foundation.Rect::from_size(size)
  let projection : OverlayProjection = { anchors: {}, surfaces: [], }
  let geometry = node_geometry(
    view.node,
    layout,
    Point(x=0.0, y=0.0),
    viewport,
    styles,
    false,
    viewport,
    viewport,
    projection,
  )
  projection.finish(viewport)
  if self.painted && previous != Some(geometry) {
    self.clear_painted_state()
  }
  // Standalone style resolution can run application producers. Invalidation
  // or disposal during that work must not restore a stale projection.
  if !self.disposed &&
    generation == self.generation &&
    paint_generation == self.paint_cache.generation &&
    self.layout is Some(current) &&
    physical_equal(current, layout) &&
    styles.theme == self.theme &&
    styles.themes == self.theme_overrides &&
    key.map(key => key.matches(view, layout)).unwrap_or(true) {
    self.geometry = Some(geometry)
    self.geometry_key = key
  } else {
    self.clear_painted_state()
  }
  geometry
}
