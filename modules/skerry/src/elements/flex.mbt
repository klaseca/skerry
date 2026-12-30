///|
pub type Flex = Styled[FlexContent, FlexStyle]

///|
struct FlexContent {
  horizontal : Bool
  batches : Children
}

///|
pub fn row() -> Flex {
  flex(true)
}

///|
pub fn column() -> Flex {
  flex(false)
}

///|
fn flex(horizontal : Bool) -> Flex {
  styled(FlexContent::{ horizontal, batches: Children(@list.List([])), }, fn(
    content,
    style,
  ) {
    @view.container(
      content.batches.build(),
      component_name=if content.horizontal { "Row" } else { "Column" },
      layout=Flex(if content.horizontal { Horizontal } else { Vertical }),
      style~,
    )
  })
}

///|
/// Snapshot the batch so later array mutations do not affect this builder.
pub impl @view.Parent for FlexContent with fn children(self, items) {
  { ..self, batches: self.batches.append(items), }
}
