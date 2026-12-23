///|
/// Build an immutable scene through the normal paint and diagnostic lifecycle.
/// Native renderers compare it with their last successful scene before replay.
/// It contains drawing values and image resources, never reactive producers.
/// Pending local changes reuse unaffected painters. Explicit recording without
/// pending work, mark_paint_dirty and direct paint refresh all painters.
pub fn UiRoot::record_scene(
  self : UiRoot,
  size~ : @foundation.Size,
  clear~ : @foundation.Color = @foundation.Color::transparent(),
) -> @foundation.Scene {
  self.scope.run(fn() {
    let refresh_all = self.dirty == Clean
    self
    .paint_scoped(size~, fn(focused_path) {
      if refresh_all {
        self.layout_state.invalidate_paint()
      }
      self.layout_state.record_scene(
        self.view,
        size~,
        focused_path~,
        show_focus=self.keyboard_focus,
        clear~,
        pointer?=self.pointer_position,
        captured_node_id?=if self.captured_scrollbar {
          None
        } else {
          self.captured_node_id
        },
        keyboard_pressed_node_id?=self.keyboard_press.map(press => press.0),
      )
    })
    .unwrap_or_else(fn() { @foundation.SceneRecorder(size).finish() })
  })
}
