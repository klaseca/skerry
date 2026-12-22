///|
pub(all) enum SemanticRole {
  Button
  Checkbox
  Radio
}

///|
priv struct SelectionState {
  source : @reactive.Binding[Bool]
  mut applied : Bool
}

///|
priv struct SemanticInfo {
  role : SemanticRole
  name : TextContent
  explicit_name : Bool
  selection : SelectionState?
  indicator : SelectionState?
}

///|
priv struct SemanticValues {
  name : String
  selected : Bool
  indicator : Bool
}

///|
fn SemanticInfo::shares_indicator(self : SemanticInfo) -> Bool {
  self.selection is Some(selection) &&
  self.indicator is Some(indicator) &&
  physical_equal(selection, indicator)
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
    let indicator = if info.shares_indicator() {
      selected
    } else {
      info.indicator.map(s => s.source.get()).unwrap_or(false)
    }
    values.set(self.id, { name, selected, indicator, })
  }
  for child in self.children.val {
    child.capture_semantics(values)
  }
}

///|
fn SemanticInfo::mount(self : SemanticInfo, host : MountContext) -> () -> Unit {
  let stop_name = if self.explicit_name {
    let binding = text_reactivity(self.name, invalidate=fn(_) { () })
    (binding.mount)(host)
  } else {
    fn() { () }
  }
  let stop_visual = match self.indicator {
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
  let stop_state = if self.selection is Some(selection) &&
    !self.shares_indicator() {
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
    source: value.to_binding(),
    applied: false,
  })
  let indicator = match node.semantics {
    Some({ indicator: Some(previous), .. }) => Some(previous)
    _ if node.painter.uses_selection => selection
    _ => None
  }
  let name = match accessible_name {
    None => node.reactivity.text_value.unwrap_or_else(fn() { TextContent("") })
    Some(value) => TextContent(value)
  }
  view_from_node({
    ..node,
    semantics: Some({
      role,
      selection,
      indicator,
      name,
      explicit_name: accessible_name is Some(_),
    }),
  })
}
