///|
/// A reusable element builder. Properties and style layers belong to each
/// builder value. The element payload determines whether children are allowed.
///
/// ```mbt check
/// test {
///   let row : @elements.Flex = @elements.row()
///   let token : @style.StyleToken[@style.FlexStyle] = @style.StyleToken("Row")
///   ignore(row.style_token(token).child(@elements.text("Mail")))
/// }
/// ```
struct Styled[E, S] {
  element : E
  styles : @style.StyleLayers[S]
  properties : @view.ViewProperties
  render : (E, S) -> @view.View
}

///|
/// Build the view only when the element is mounted. The callback receives
/// the ordered style layers with token and binding sources still intact.
/// The SourceStyle bound ensures the result implements Content even though
/// style resolution is deferred until build.
///
/// ```mbt check
/// test {
///   let label = @elements.styled("Count", fn(title, style : @style.TextStyle) {
///     @elements.text(title).style(style).build()
///   })
///   ignore(label.debug(name="count"))
/// }
/// ```
#warnings("-53")
pub fn[E, S : @style.SourceStyle] styled(
  element : E,
  render : (E, S) -> @view.View,
) -> Styled[E, S] {
  {
    element,
    styles: @style.StyleLayers(),
    properties: Default::default(),
    render,
  }
}

///|
pub fn[E, S] Styled::style(self : Styled[E, S], value : S) -> Styled[E, S] {
  { ..self, styles: self.styles.style(value), }
}

///|
pub fn[E, S] Styled::style_token(
  self : Styled[E, S],
  token : @style.StyleToken[S],
) -> Styled[E, S] {
  { ..self, styles: self.styles.style_token(token), }
}

///|
pub impl[E, S] @view.Element for Styled[E, S] with fn properties(self) {
  self.properties
}

///|
pub impl[E, S] @view.Element for Styled[E, S] with fn with_properties(
  self,
  properties,
) {
  { ..self, properties, }
}

///|
pub extend Styled with @view.Element::{
  accessible_name,
  disabled,
  debug,
  component,
  clip,
  translated,
}

///|
pub impl[E : @view.Parent, S] @view.Parent for Styled[E, S] with fn children(
  self,
  items,
) {
  { ..self, element: self.element.children(items), }
}

///|
pub extend Styled with @view.Parent::{child, children}

///|
/// Render once and pass the view to the component before applying outer
/// properties. The callback applies them with apply or apply_interactive.
///
/// ```mbt check
/// test {
///   let button = @elements.row().child(@elements.text("Save"))
///   ignore(
///     button.build_with(fn(child, props) {
///       props.apply_interactive(child).semantics(Button)
///     }),
///   )
/// }
/// ```
pub fn[E, S : @style.SourceStyle] Styled::build_with(
  self : Styled[E, S],
  finish : (@view.View, @view.ViewProperties) -> @view.View,
) -> @view.View {
  finish((self.render)(self.element, self.styles.as_style()), self.properties)
}

///|
pub impl[E, S : @style.SourceStyle] @view.Content for Styled[E, S] with fn build(
  self,
) {
  self.build_with((child, props) => props.apply(child))
}

///|
pub extend Styled with @view.Content::{build}

///|
pub impl[E] FlexStyled for Styled[E, FlexStyle] with fn update_style(self, f) {
  { ..self, styles: f(self.styles), }
}

///|
pub impl[E] BoxStyled for Styled[E, @style.BoxStyle] with fn update_style(
  self,
  f,
) {
  { ..self, styles: f(self.styles), }
}
