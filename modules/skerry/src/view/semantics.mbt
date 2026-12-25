///|
#derive(Eq)
pub(all) enum SemanticRole {
  Button
  Checkbox
  Radio
}

///|
priv struct SelectionState {
  role : SemanticRole
  source : @reactive.Binding[Bool]
  mut applied : Bool
}

///|
priv struct SemanticInfo {
  role : SemanticRole?
  name : TextContent
  explicit_name : Bool
  selection : SelectionState?
}

///|
fn UiNode::named(self : UiNode, value : &@value.StringValue) -> SemanticInfo {
  let name = TextContent(value)
  match self.semantics {
    Some(info) => { ..info, name, explicit_name: true, }
    None => { role: None, name, explicit_name: true, selection: None, }
  }
}

///|
/// A name alone is not a boundary for indicator focus and selection.
fn UiNode::has_role(self : UiNode) -> Bool {
  self.semantics is Some({ role: Some(_), .. })
}

///|
priv struct SemanticValues {
  name : String
  selected : Bool
  indicator : Bool
}

///|
fn SemanticInfo::shares_selection(self : SemanticInfo, node : UiNode) -> Bool {
  self.selection is Some(selection) &&
  node.visual_selection is Some(visual) &&
  physical_equal(selection, visual)
}

///|
// Snapshot the visual and diagnostic values together, before standalone paint.
fn UiNode::capture_semantics(
  self : UiNode,
  values : Map[Int32, SemanticValues],
) -> Unit {
  if self.semantics is Some(info) {
    let name = if info.explicit_name {
      info.name.source.get()
    } else {
      info.name.get()
    }
    let selected = info.selection.map(s => s.source.get()).unwrap_or(false)
    let indicator = if info.shares_selection(self) {
      selected
    } else {
      self.visual_selection.map(s => s.source.get()).unwrap_or(false)
    }
    values.set(self.id, { name, selected, indicator, })
  }
  for child in self.children.val {
    child.capture_semantics(values)
  }
}

///|
fn UiNode::mount_semantics(
  self : UiNode,
  host : MountContext,
  info : SemanticInfo,
) -> () -> Unit {
  let stop_name = if info.explicit_name {
    let binding = text_reactivity(info.name, invalidate=fn(_) { () })
    (binding.mount)(host)
  } else {
    fn() { () }
  }
  let stop_visual = match self.visual_selection {
    None => fn() { () }
    Some(indicator) => {
      let initial = Ref(true)
      indicator.source.subscribe(fn(next) {
        indicator.applied = next
        if !initial.val {
          host.invalidate_paint()
        }
        initial.val = false
      })
    }
  }
  let stop_state = if info.selection is Some(selection) &&
    !info.shares_selection(self) {
    selection.source.subscribe(fn(next) { selection.applied = next })
  } else {
    fn() { () }
  }
  fn() {
    stop_state()
    stop_visual()
    stop_name()
  }
}

///|
/// Attach a role to the existing node, preserving its layout and ID.
/// Checkbox reads checked and Radio reads selected. Both default to false.
/// A painter using selection keeps its first choice state across role overrides.
pub fn View::semantics(
  self : View,
  role : SemanticRole,
  checked? : &@value.BoolValue,
  selected? : &@value.BoolValue,
  accessible_name? : &@value.StringValue,
) -> View {
  let node = self.node
  let source : &@value.BoolValue? = match role {
    Button => None
    Checkbox => Some(checked.unwrap_or(false))
    Radio => Some(selected.unwrap_or(false))
  }
  let selection = source.map(value => SelectionState::{
    role,
    source: value.to_binding(),
    applied: false,
  })
  let visual_selection = match node.visual_selection {
    Some(_) => node.visual_selection
    None if selection is Some(_) &&
      (node.painter.uses_selection || node.has_indicator(role)) => selection
    None => None
  }
  let (name, explicit_name) = match (accessible_name, node.semantics) {
    (Some(value), _) => (TextContent(value), true)
    (None, Some({ explicit_name: true, name, .. })) => (name, true)
    _ => (node.semantic_label().unwrap_or_else(fn() { TextContent("") }), false)
  }
  view_from_node({
    ..node,
    visual_selection,
    semantics: Some({ role: Some(role), selection, name, explicit_name, }),
  })
}

///|
// Dynamic branches may insert an indicator after the root has mounted.
fn UiNode::has_indicator(self : UiNode, role : SemanticRole) -> Bool {
  self.reactivity.manages_children ||
  self.children.val.any(child => {
    !child.has_role() &&
    (
      (child.indicator_for is Some(part) && part.role == role) ||
      child.painter.uses_selection ||
      child.has_indicator(role)
    )
  })
}

///|
// A single direct text leaf can supply the name without another subscription.
// Dynamic children can be replaced, so never retain their initial label.
fn UiNode::semantic_label(self : UiNode) -> TextContent? {
  if self.reactivity.text_value is Some(_) || self.reactivity.manages_children {
    return self.reactivity.text_value
  }
  let mut label = None
  for child in self.children.val {
    if !child.is_decorative() &&
      !child.has_role() &&
      child.reactivity.text_value is Some(text) {
      if label is Some(_) {
        return None
      }
      label = Some(text)
    }
  }
  label
}
