///|
/// Keep batches in reverse order so appending never copies earlier children.
priv struct Children(@list.List[ReadOnlyArray[&@view.Content]])

///|
fn Children::append(self : Children, items : Array[&@view.Content]) -> Children {
  guard !items.is_empty() else { return self }
  Children(@list.List::cons(ReadOnlyArray::from_array(items[:]), self.0))
}

///|
fn Children::build(self : Children) -> Array[@view.View] {
  let children = []
  for batch in self.0.rev() {
    for item in batch {
      children.push(@view.Content::build(item))
    }
  }
  children
}
