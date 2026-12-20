///|
/// Application startup and window configuration.
pub using @runtime {
  type App,
  type ThemeMode,
  type ColorScheme,
  current_app,
  type WindowOptions,
}

///|
/// The host supplies presentation surfaces; the renderer selects a supported
/// protocol. The text service is selected separately. All three are initialized
/// before App::mount.
pub fn run(
  app : @runtime.App,
  host~ : @host.AppHost = @sdl_host.run,
  renderer~ : @render.RendererFactory = @skia_render.raster_renderer,
  text~ : @text.TextLayoutFactory = @skia_text.text_layout_system,
) -> Unit raise {
  host(app, renderer, text)
}
