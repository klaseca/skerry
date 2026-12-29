///|
priv struct PaintKey {
  foreground : InheritedText
  frame : @foundation.Rect
  padding : @foundation.Insets
  font : @foundation.FontSpec
  theme : @style.Theme
  styles : ReadOnlyArray[@style.StyleDeclaration]
  state : @foundation.ControlState
}

///|
fn PaintKey::matches(
  self : PaintKey,
  context : PaintContext,
  frame : @foundation.Rect,
) -> Bool {
  // Applied themes and declarations are immutable. Shared values need no deep
  // comparison; freshly resolved equal declarations still compare by value.
  guard self.frame == frame &&
    self.padding == context.padding &&
    self.font == context.font &&
    self.state == context.state &&
    self.foreground == context.foreground &&
    (physical_equal(self.theme, context.theme) || self.theme == context.theme) &&
    self.styles.length() == context.styles.length() else {
    return false
  }
  for index, style in self.styles {
    let other = context.styles[index]
    if !physical_equal(style, other) && style != other {
      return false
    }
  }
  true
}

///|
priv struct CachedPaint {
  key : PaintKey
  commands : @foundation.SceneBlock
}

///|
priv struct PaintEntry {
  parent : Int32?
  interaction_part : Int32?
  mut paint : CachedPaint?
  mut block : @foundation.SceneBlock?
  mut revision : Int32
}

///|
priv struct PaintCache {
  mut entries : Map[Int32, PaintEntry]
  mut geometry : NodeGeometry?
  mut layers : Array[CachedPaintLayer]
  mut pointer : @foundation.Point?
  mut interaction : PaintInteraction
  mut dirty : @hashset.HashSet[Int32]
  mut generation : Int32
}

///|
fn PaintCache::PaintCache() -> PaintCache {
  {
    entries: {},
    geometry: None,
    layers: [],
    pointer: None,
    interaction: {
      focus: None,
      focus_ring: None,
      hover: None,
      pointer_press: None,
      key_press: None,
    },
    dirty: @hashset.HashSet([]),
    generation: 0,
  }
}

///|
priv struct PaintRecording {
  recorder : @foundation.SceneRecorder
  cache : PaintCache
  dirty : @hashset.HashSet[Int32]
  generation : Int32
}

///|
fn PaintCache::begin(
  self : PaintCache,
  recorder : @foundation.SceneRecorder,
) -> PaintRecording {
  let dirty = self.dirty
  self.dirty = @hashset.HashSet([])
  self.generation += 1
  { recorder, cache: self, dirty, generation: self.generation, }
}

///|
/// Invalidate recorded paint for a node and its descendants. Omitting the ID
/// invalidates every painter, including those reading manually managed state.
/// Custom recording hosts forward mount_reactivity's on_paint_change here,
/// using invalidate_paint(node_id=id).
/// Layout and the text measurement cache are retained.
pub fn LayoutState::invalidate_paint(
  self : LayoutState,
  node_id? : Int32,
) -> Unit {
  let cache = self.paint_cache
  match node_id {
    Some(id) => {
      guard !self.disposed else { return }
      if cache.entries.get(id) is Some(entry) {
        entry.paint = None
      }
      cache.invalidate_branch(id)
      cache.dirty.insert(id)
    }
    None => {
      self.invalidate_geometry()
      cache.entries = {}
      cache.geometry = None
      cache.layers = []
      cache.dirty.clear()
      cache.generation += 1
    }
  }
}

///|
fn PaintRecording::is_dirty(self : PaintRecording, id : Int32) -> Bool {
  self.cache.generation != self.generation ||
  self.dirty.contains(id) ||
  self.cache.dirty.contains(id)
}

///|
fn PaintRecording::dirty_ancestor(
  self : PaintRecording,
  root : UiNode,
  path : Array[Int32],
) -> Bool {
  let mut node = root
  for index in path {
    if self.is_dirty(node.id) {
      return true
    }
    guard node.children.val.get(index) is Some(child) else { return true }
    node = child
  }
  self.is_dirty(node.id)
}

///|
fn PaintRecording::paint(
  self : PaintRecording,
  node : UiNode,
  context : PaintContext,
  frame : @foundation.Rect,
  force : Bool,
) -> Unit {
  let entry = self.cache.entries.get(node.id)
  if !force &&
    !self.is_dirty(node.id) &&
    entry is Some({ paint: Some(previous), .. }) &&
    previous.key.matches(context, frame) &&
    self.recorder.reuse_fragment(previous.commands) {
    return
  }
  let key : PaintKey = {
    foreground: context.foreground,
    frame,
    padding: context.padding,
    font: context.font,
    theme: context.theme,
    styles: context.styles,
    state: context.state,
  }
  let commands = self.recorder.record_fragment(fn() {
    (node.painter.paint)(context, frame)
  })
  if self.cache.generation == self.generation &&
    !self.cache.dirty.contains(node.id) &&
    node.lifecycle.phase is Mounted &&
    entry is Some(entry) {
    entry.paint = Some({ key, commands, })
  }
}

///|
fn PaintCache::invalidate_branch(self : PaintCache, id : Int32) -> Unit {
  let mut id = Some(id)
  while id is Some(current) {
    guard self.entries.get(current) is Some(entry) else { break }
    entry.block = None
    entry.revision += 1
    id = entry.parent
  }
}

///|
fn PaintRecording::reuse_branch(
  self : PaintRecording,
  node : UiNode,
  foreground : InheritedText,
  force : Bool,
) -> Bool {
  !force &&
  !self.is_dirty(node.id) &&
  self.cache.entries.get(node.id) is Some(entry) &&
  entry.paint is Some(previous) &&
  previous.key.foreground == foreground &&
  entry.block is Some(block) &&
  self.recorder.reuse_fragment(block)
}

///|
fn PaintRecording::record_branch(
  self : PaintRecording,
  node : UiNode,
  draw : () -> Unit,
) -> Unit {
  let entry = self.cache.entries.get(node.id)
  let revision = entry.map(entry => entry.revision)
  let block = self.recorder.record_fragment(draw)
  if self.cache.generation == self.generation &&
    entry is Some(entry) &&
    revision == Some(entry.revision) &&
    node.lifecycle.phase is Mounted {
    entry.block = Some(block)
  }
}
