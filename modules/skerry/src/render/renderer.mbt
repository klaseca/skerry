///|
/// Initializes drawing resources using a presentation surface supplied by a host.
pub type RendererFactory = (&SurfaceFactory) -> &Renderer raise

///|
/// A renderer attached to a host-owned surface. Its drawing resources are
/// disposed before the host releases the native context and window. Text
/// services are selected and owned independently by the application host.
pub(open) trait Renderer {
  fn surface(Self) -> &Surface
  fn render(Self, @runtime.UiRoot, Int32, Int32, Double, @foundation.Color) -> Unit raise
  /// Discard trust in preserved pixels after target replacement or content loss.
  fn invalidate(Self) -> Unit
  /// Release renderer-owned resources while its surface is still alive.
  fn dispose(Self) -> Unit
  /// Identifies the renderer in diagnostics.
  fn name(Self) -> String
}
