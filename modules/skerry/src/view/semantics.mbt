///|
pub(all) enum SemanticRole {
  Button
}

///|
priv struct SemanticInfo {
  role : SemanticRole
  name : TextContent
}

///|
/// Attach a role to the existing node, preserving its layout and ID.
/// Explicit names have their own paint-only subscription. A text leaf can
/// share its applied content with diagnostics without a second subscription.
pub fn View::semantics(
  self : View,
  role : SemanticRole,
  accessible_name? : &@value.StringValue,
) -> View {
  let node = self.node
  let previous = node.reactivity
  let (name, reactivity) = match accessible_name {
    None =>
      (previous.text_value.unwrap_or_else(fn() { TextContent("") }), previous)
    Some(value) => {
      let name = TextContent(value)
      let binding = text_reactivity(name, invalidate=fn(host) {
        host.invalidate_paint()
      })
      (name, previous.with_subscription(binding))
    }
  }
  view_from_node({ ..node, reactivity, semantics: Some({ role, name, }), })
}
