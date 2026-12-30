///|
pub type Stack = Styled[StackContent, @style.BoxStyle]

///|
struct StackContent {
  fragment : Bool
  batches : Children
}

///|
pub fn stack() -> Stack {
  stack_content(false)
}

///|
pub fn fragment() -> Stack {
  stack_content(true)
}

///|
fn stack_content(fragment : Bool) -> Stack {
  styled(StackContent::{ fragment, batches: Children(@list.List([])), }, fn(
    content,
    style,
  ) {
    @view.container(
      content.batches.build(),
      component_name=if content.fragment { "Fragment" } else { "Stack" },
      layout=Stack,
      style~,
    )
  })
}

///|
pub impl @view.Parent for StackContent with fn children(self, items) {
  { ..self, batches: self.batches.append(items), }
}
