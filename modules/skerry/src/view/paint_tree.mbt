///|
pub fn LayoutState::paint(
  self : LayoutState,
  view : View,
  size~ : @foundation.Size,
  renderer : &@foundation.SceneRenderer,
  focused_path~ : Array[Int32]?,
  show_focus~ : Bool = true,
  pointer? : @foundation.Point,
  captured_node_id? : Int32,
  keyboard_pressed_node_id? : Int32,
  clear~ : @foundation.Color = @foundation.Color::transparent(),
) -> Unit {
  self.invalidate_paint()
  view.with_applied_values(fn() {
    self.paint_materialized(
      view,
      size~,
      renderer,
      focused_path~,
      show_focus~,
      pointer?,
      captured_node_id?,
      keyboard_pressed_node_id?,
      clear~,
    )
  })
}

///|
fn LayoutState::paint_materialized(
  self : LayoutState,
  view : View,
  size~ : @foundation.Size,
  renderer : &@foundation.SceneRenderer,
  focused_path~ : Array[Int32]?,
  show_focus~ : Bool = true,
  pointer? : @foundation.Point,
  captured_node_id? : Int32,
  keyboard_pressed_node_id? : Int32,
  clear~ : @foundation.Color,
  recording~ : PaintRecording? = None,
) -> Unit {
  let layouts = self.layout_count
  let passes = self.layout_pass_count
  let measures = self.text_measure_count()
  let profile_generation = self.profile_generation
  let theme = self.theme
  let overrides = self.theme_overrides.copy()
  // Only this paint's layout time is needed. Do not accumulate elapsed times
  // indefinitely or mix earlier input layout into the paint phase.
  self.layout_ms = 0.0
  let timing = self.profile_clock.map(clock => {
    (clock, @reactive.untracked(clock))
  })
  self.clear_painted_state()
  renderer.clear(clear)
  let semantics = if view.node.lifecycle.phase is Mounted {
    None
  } else {
    let values = Map([])
    view.node.capture_semantics(values)
    Some(values)
  }
  let layout = self.layout(view, size~)
  let geometry = self.project_geometry(
    view,
    layout,
    size,
    StyleContext(theme, overrides),
  )
  let target = focused_path.bind(path => geometry_at_path(geometry, path, 0))
  let focus = target.map(node => node.id)
  let key_press = if keyboard_pressed_node_id == focus { focus } else { None }
  let focus_ring = if show_focus {
    target.map(node => node.interaction_part.unwrap_or(node.id))
  } else {
    None
  }
  let context = PaintContext(
    focus_ring~,
    renderer,
    standalone=semantics,
    text_layout_system=self.text_layout_system,
    theme~,
  )
  // Resolve hover from exactly the projection that is being drawn, including
  // scrolling, clipping, resizing and structural updates under a stationary mouse.
  let hovered = match recording {
    Some(recording) => recording.hovered(view.node, geometry, pointer)
    None =>
      match pointer {
        Some(point) =>
          match hit_test_tree(view.node, geometry, point, []) {
            HitFound(target) if !target.scrollbar => Some(target.node_id)
            _ => None
          }
        None => None
      }
  }
  let pointer_pressed = if captured_node_id == hovered { hovered } else { None }
  let layers = match recording {
    Some(recording) => {
      recording.prepare(
        view.node,
        geometry,
        {
          focus,
          focus_ring,
          hover: hovered,
          pointer_press: pointer_pressed,
          key_press,
        },
        pointer,
      )
      recording.overlay_layers(view.node, geometry)
    }
    None => {
      let layers = []
      collect_overlay_layers(view.node, geometry, [], layers)
      ordered_overlay_layers(layers)
    }
  }
  paint_node(
    view.node,
    geometry,
    [],
    focused_path,
    hovered,
    pointer_pressed,
    key_press,
    None,
    context,
    recording,
    false,
  )
  for layer in layers {
    if layer.node.children.val.is_empty() {
      continue
    }
    // Layers paint outside the ancestor traversal, even when it was cached.
    let mut ancestor = geometry
    let mut foreground = context.foreground
    for index in layer.path {
      let state = node_control_state(
        ancestor,
        focus == Some(ancestor.id),
        focus_ring,
        hovered,
        pointer_pressed,
        key_press,
      )
      foreground = ancestor.child_text(foreground, state)
      ancestor = ancestor.children[index]
    }
    paint_node(
      layer.node,
      layer.geometry,
      layer.path,
      focused_path,
      hovered,
      pointer_pressed,
      key_press,
      None,
      { ..context, foreground, },
      recording,
      recording
      .map(recording => recording.dirty_ancestor(view.node, layer.path))
      .unwrap_or(false),
    )
  }
  // Input during a painter can compute another layout. Only the projection
  // actually drawn by this call may be reported as painted geometry.
  self.painted = self.layout is Some(cached) &&
    physical_equal(cached, layout) &&
    self.geometry is Some(current) &&
    physical_equal(current, geometry) &&
    self.geometry_key.map(key => key.matches(view, layout)).unwrap_or(true) &&
    !self.disposed &&
    self.size == Some(size) &&
    self.theme == theme &&
    self.theme_overrides == overrides
  if self.painted {
    self.painted_semantics = semantics
    self.painted_focus = focused_path.map(path => path.copy())
    self.painted_ring = focus_ring
    self.painted_hover = hovered
    self.painted_pointer_press = pointer_pressed
    self.painted_key_press = key_press
  }
  let mut layout_ms = None
  let mut paint_ms = None
  if timing is Some((clock, start)) &&
    profile_generation == self.profile_generation {
    let end = @reactive.untracked(clock)
    if profile_generation == self.profile_generation {
      layout_ms = Some(self.layout_ms)
      paint_ms = Some(end - start - self.layout_ms)
    }
  }
  self.last_paint_stats = Some({
    layout_count: self.layout_count - layouts,
    layout_pass_count: self.layout_pass_count - passes,
    text_measure_count: self.text_measure_count() - measures,
    layout_ms,
    paint_ms,
  })
}

///|
fn paint_node(
  node : UiNode,
  geometry : NodeGeometry,
  path : Array[Int32],
  focused_path : Array[Int32]?,
  hovered : Int32?,
  pointer_pressed : Int32?,
  key_pressed : Int32?,
  parent_clip : @foundation.Rect?,
  context : PaintContext,
  recording : PaintRecording?,
  force : Bool,
) -> Unit {
  guard !geometry.clip.is_empty() else { return }
  if recording is Some(_) && node.lifecycle.phase is Disposed {
    return
  }
  if recording is Some(recording) {
    if recording.reuse_branch(node, context.foreground, force) {
      return
    }
    recording.record_branch(node, fn() {
      paint_node_contents(
        node,
        geometry,
        path,
        focused_path,
        hovered,
        pointer_pressed,
        key_pressed,
        parent_clip,
        context,
        Some(recording),
        force,
      )
    })
  } else {
    paint_node_contents(
      node,
      geometry,
      path,
      focused_path,
      hovered,
      pointer_pressed,
      key_pressed,
      parent_clip,
      context,
      None,
      force,
    )
  }
}

///|
fn paint_node_contents(
  node : UiNode,
  geometry : NodeGeometry,
  path : Array[Int32],
  focused_path : Array[Int32]?,
  hovered : Int32?,
  pointer_pressed : Int32?,
  key_pressed : Int32?,
  parent_clip : @foundation.Rect?,
  context : PaintContext,
  recording : PaintRecording?,
  force : Bool,
) -> Unit {
  let state = node_control_state(
    geometry,
    path_is_focused(path, focused_path),
    context.focus_ring,
    hovered,
    pointer_pressed,
    key_pressed,
  )
  let active_choice = match node.visual_selection {
    Some(indicator) => {
      let value = match context.standalone {
        Some(values) => values[node.id].indicator
        None => indicator.applied
      }
      if value {
        Some(indicator.role)
      } else {
        None
      }
    }
    None if node.has_role() || node.is_overlay() => None
    None => context.active_choice
  }
  let context = {
    ..context,
    selected: node.painter.uses_selection && active_choice is Some(_),
    active_choice,
    clipped: node.geometry is Some({ clip_frame: true, .. }),
    theme: geometry.theme,
    font: geometry.font,
    padding: geometry.padding,
    styles: geometry.styles,
  }
  let push_clip = parent_clip != Some(geometry.clip)
  if push_clip {
    context.renderer.push_clip(geometry.clip)
  }
  defer (fn() { if push_clip { context.renderer.pop_clip() } })()
  let context = context.with_state(state)
  let force = force ||
    recording.map(recording => recording.is_dirty(node.id)).unwrap_or(false)
  let opacity = geometry.opacity(state).unwrap_or(1.0)
  fn draw() {
    match recording {
      Some(recording) => recording.paint(node, context, geometry.frame, force)
      None => (node.painter.paint)(context, geometry.frame)
    }
    if node.indicator_for is Some({ role, always_visible: false, }) &&
      context.active_choice != Some(role) {
      return
    }
    let child_context = if geometry.children.is_empty() {
      context
    } else {
      { ..context, foreground: geometry.child_text(context.foreground, state), }
    }
    for index, child_geometry in geometry.children {
      if node.children.val.get(index) is Some(child) &&
        child.id == child_geometry.id {
        if child.is_overlay() {
          continue
        }
        let child_path = path.copy()
        child_path.push(index)
        paint_node(
          child,
          child_geometry,
          child_path,
          focused_path,
          hovered,
          pointer_pressed,
          key_pressed,
          Some(geometry.clip),
          child_context,
          recording,
          force,
        )
      }
    }
    paint_scrollbar(geometry, context)
  }
  if opacity < 1.0 {
    context.renderer.with_opacity(opacity, fn() { draw() })
  } else {
    draw()
  }
}

///|
/// Record drawing commands, reusing unchanged mounted painters. Forward local
/// paint invalidations to invalidate_paint(node_id=id), and invalidate globally when
/// manually managed painter state changes. Unmounted views always record fresh.
/// Direct paint remains an uncached reference path. Both paths share geometry,
/// layout, hover resolution and diagnostics.
pub fn LayoutState::record_scene(
  self : LayoutState,
  view : View,
  size~ : @foundation.Size,
  focused_path~ : Array[Int32]?,
  show_focus~ : Bool = true,
  pointer? : @foundation.Point,
  captured_node_id? : Int32,
  keyboard_pressed_node_id? : Int32,
  clear~ : @foundation.Color = @foundation.Color::transparent(),
) -> @foundation.Scene {
  let recorder = @foundation.SceneRecorder(size)
  if self.disposed || !(view.node.lifecycle.phase is Mounted) {
    self.paint(
      view,
      size~,
      recorder,
      focused_path~,
      show_focus~,
      pointer?,
      captured_node_id?,
      keyboard_pressed_node_id?,
      clear~,
    )
    return recorder.finish()
  }
  let recording = self.paint_cache.begin(recorder)
  view.with_applied_values(fn() {
    self.paint_materialized(
      view,
      size~,
      recorder,
      focused_path~,
      show_focus~,
      pointer?,
      captured_node_id?,
      keyboard_pressed_node_id?,
      clear~,
      recording=Some(recording),
    )
  })
  recorder.finish()
}

///|
/// Return the last painted hover target without layout or application callbacks.
pub fn LayoutState::hovered_node_id(self : LayoutState) -> Int32? {
  if self.painted {
    self.painted_hover
  } else {
    None
  }
}

///|
fn node_control_state(
  geometry : NodeGeometry,
  focused : Bool,
  focus_ring : Int32?,
  hovered : Int32?,
  pointer_pressed : Int32?,
  key_pressed : Int32?,
) -> @foundation.ControlState {
  let disabled = geometry.disabled
  let owner = geometry.interaction_owner
  {
    hovered: !disabled && hovered == Some(owner),
    pressed: !disabled &&
    (pointer_pressed == Some(owner) || key_pressed == Some(owner)),
    focused: !disabled && focused,
    focus_visible: !disabled && focus_ring == Some(geometry.id),
    disabled,
  }
}

///|
fn path_is_focused(path : Array[Int32], focused_path : Array[Int32]?) -> Bool {
  match focused_path {
    Some(target) => same_path(path, target)
    None => false
  }
}

///|
fn same_path(left : Array[Int32], right : Array[Int32]) -> Bool {
  if left.length() != right.length() {
    false
  } else {
    for index in 0..<left.length() {
      if left[index] != right[index] {
        return false
      }
    }
    true
  }
}
