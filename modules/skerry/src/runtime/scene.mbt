///|
/// Build an immutable scene through the normal paint and diagnostic lifecycle.
/// Native renderers compare it with their last successful scene before replay.
/// It contains drawing values and image resources, never reactive producers.
pub fn UiRoot::record_scene(
  self : UiRoot,
  size~ : @foundation.Size,
  clear~ : @foundation.Color = @foundation.Color::transparent(),
) -> @foundation.Scene {
  let recorder = @foundation.SceneRecorder(size)
  self.paint(recorder, size~, clear~)
  recorder.finish()
}
