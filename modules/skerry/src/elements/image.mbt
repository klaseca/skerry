///|
pub type Image = Styled[ImageContent, ImageStyle]

///|
struct ImageContent(&@value.ImageValue)

///|
pub fn image(value : &@value.ImageValue) -> Image {
  styled(ImageContent(value), (content, style) => @raw.image(content.0, style~))
}
