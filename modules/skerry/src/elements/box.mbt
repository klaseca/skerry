///|
pub type Box = Styled[BoxContent, @style.BoxStyle]

///|
struct BoxContent(Double?)

///|
pub fn box() -> Box {
  styled(BoxContent(None), build_box)
}

///|
pub fn fill_box(height : Double) -> Box {
  styled(BoxContent(Some(height)), build_box)
}

///|
fn build_box(content : BoxContent, style : @style.BoxStyle) -> @view.View {
  match content.0 {
    None => @raw.box(style~)
    Some(height) => @raw.fill_box(height, style~)
  }
}
