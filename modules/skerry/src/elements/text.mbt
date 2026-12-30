///|
pub type Text = Styled[TextContent, TextStyle]

///|
struct TextContent(&@value.StringValue)

///|
pub fn text(value : &@value.StringValue) -> Text {
  styled(TextContent(value), (content, style) => @raw.text(content.0, style~))
}

///|
/// Format a reactive value using Show.
pub fn[T : Show] text_of(value : @reactive.Signal[T]) -> Text {
  text(@reactive.bind(fn() { value.get().to_string() }))
}
