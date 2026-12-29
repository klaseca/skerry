///|
pub fn show(
  condition : () -> Bool,
  render : () -> @view.View,
) -> @view.Fragment {
  @view.show(condition, fn() { Factory(render) })
}

///|
pub fn[T, K : Eq] for_each(
  items : () -> Array[T],
  key : (T) -> K,
  render : (() -> T) -> @view.View,
  key_label? : (K) -> String,
) -> @view.Fragment {
  @view.for_each(
    items,
    key,
    fn(get) { Factory(fn() { render(get) }) },
    key_label?,
  )
}

///|
pub fn style_scope(
  light_theme? : &@value.ThemeSource,
  dark_theme? : &@value.ThemeSource,
  styles~ : @style.Styles = Styles(),
  inherit_styles~ : Bool = true,
  content : () -> @view.View,
) -> @view.Fragment {
  @view.style_scope(light_theme?, dark_theme?, styles~, inherit_styles~, fn() {
    Factory(content)
  })
}
