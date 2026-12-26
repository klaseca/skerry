///|
let aligned_row : @elements.Flex = @elements.row().style(
  @elements.FlexStyle().align_items(Center),
)

///|
let centered_row : @elements.Flex = @elements.row().style(
  @elements.FlexStyle().align_items(Center).justify_content(Center),
)
