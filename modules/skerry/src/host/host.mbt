///|
/// Owns the window, platform events and application loop. Initializes the
/// selected renderer and text service before mounting; disposes them on exit,
/// releasing drawing resources before the native surfaces they depend on.
pub type AppHost = (
  @runtime.App,
  @render.RendererFactory,
  @text.TextLayoutFactory,
) -> Unit raise
