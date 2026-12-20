///|
/// Display a shared image. Equal-sized replacements repaint without layout.
pub fn image(
  value : &@value.ImageValue,
  style? : ImageStyle,
  disabled? : &@value.BoolValue,
) -> @view.View {
  @view.image_leaf(value.to_binding(), style.unwrap_or(ImageStyle()), disabled?)
}
