///|
/// Observe pointer entry and exit for this element and its logical descendants,
/// including floating content. Moving between descendants keeps hover active.
/// This preserves focus behavior and does not add a wrapper element.
///
/// ```mbt check
/// test {
///   let hovered = @reactive.signal(false)
///   let view = @fixture.box(style=@style.BoxStyle().width(80.0).height(40.0)).on_hover(fn(
///       inside,
///     ) {
///       hovered.set(inside)
///     },
///   )
///   ignore(view)
/// }
/// ```
pub fn View::on_hover(self : View, on_change : (Bool) -> Unit) -> View {
  let previous = self.node.events.on_hover
  let on_change = @reactive.scoped_handler(on_change)
  view_from_node({
    ..self.node,
    events: {
      ..self.node.events,
      hit_testable: true,
      on_hover: Some(fn(hovered) {
        if previous is Some(handler) {
          handler(hovered)
        }
        on_change(hovered)
      }),
    },
  })
}

///|
/// Host protocol for hover observers along a hit path, from outermost to
/// innermost. Hosts deliver exits in reverse order and entries in forward order.
/// Recheck node identity before invoking callbacks, which may detach content.
pub struct HoverTarget {
  node_id : Int32
  on_change : (Bool) -> Unit
}

///|
pub fn View::hover_targets(
  self : View,
  path : Array[Int32],
) -> Array[HoverTarget] {
  let result = []
  let mut node = self.node
  let mut layer = node
  for depth in 0..<=path.length() {
    guard layer.enter_input(node) is Some(next) else { break }
    layer = next
    if node.events.on_hover is Some(on_change) {
      result.push({ node_id: node.id, on_change, })
    }
    if path.get(depth) is Some(index) &&
      node.children.val.get(index) is Some(child) {
      node = child
    } else {
      break
    }
  }
  result
}
