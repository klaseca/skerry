///|
/// Low-level tests construct instances directly inside the root scope.
priv struct Factory(() -> @view.View)

///|
impl @view.Content for Factory with fn build(self) {
  (self.0)()
}

///|
pub fn mount(
  create : () -> @view.View,
  text_layout_system~ : @text.TextLayoutSystem,
  theme? : @style.Theme,
  color_scheme? : @style.ColorScheme,
  providers? : Array[@reactive.ContextBinding],
  clock? : () -> Double,
) -> @runtime.UiRoot {
  @runtime.mount(
    fn() { Factory(create) },
    text_layout_system~,
    theme?,
    color_scheme?,
    providers?,
    clock?,
  )
}

///|
pub fn app(
  title? : String,
  width? : Int32,
  height? : Int32,
  clear? : @foundation.Color,
  theme_mode? : @runtime.ThemeMode,
  light_theme? : &@value.ThemeSource,
  dark_theme? : &@value.ThemeSource,
  providers? : Array[@reactive.ContextBinding],
  content~ : () -> @view.View,
  on_mount? : (@runtime.UiRoot) -> Unit,
) -> @runtime.App {
  @runtime.App(
    title?,
    width?,
    height?,
    clear?,
    theme_mode?,
    light_theme?,
    dark_theme?,
    providers?,
    content=fn() { Factory(content) },
    on_mount?,
  )
}
