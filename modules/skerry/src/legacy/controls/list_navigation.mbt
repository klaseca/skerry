///|
priv struct ListNavigation {
  scope : @reactive.Scope
  mut entries : Array[@view.View]
  mut labels : Array[@view.TextContent]
  mut host : @view.MountContext?
  mut active : Int32?
  mut prefix : String
  mut last_input : Double
}

///|
fn ListNavigation::ListNavigation() -> ListNavigation {
  let session : ListNavigation = {
    scope: @reactive.Scope::current().unwrap(),
    entries: [],
    labels: [],
    host: None,
    active: None,
    prefix: "",
    last_input: 0.0,
  }
  @reactive.on_cleanup(fn() {
    // Entries capture their navigation in handlers. Release that side of the cycle.
    session.host = None
    session.entries = []
    session.labels = []
  })
  session
}

///|
fn ListNavigation::enabled(self : ListNavigation, index : Int32) -> Bool {
  !self.scope.is_disposed() && self.entries[index].is_enabled_path([])
}

///|
fn ListNavigation::focus(self : ListNavigation, index : Int32) -> Unit {
  if self.enabled(index) &&
    self.host is Some(host) &&
    self.entries[index].node_id_at_path([]) is Some(id) {
    if host.request_focus(id) && !self.scope.is_disposed() {
      self.active = Some(index)
    }
  }
}

///|
fn ListNavigation::edge(self : ListNavigation, last~ : Bool = false) -> Int32? {
  if last {
    for index in (self.entries.length() - 1)>=..0 {
      if self.enabled(index) {
        return Some(index)
      }
    }
  } else {
    for index in 0..<self.entries.length() {
      if self.enabled(index) {
        return Some(index)
      }
    }
  }
  None
}

///|
fn ListNavigation::step(self : ListNavigation, forward : Bool) -> Unit {
  let count = self.entries.length()
  guard count > 0 else { return }
  let start = self.active.unwrap_or(if forward { count - 1 } else { 0 })
  for step in 1..<=count {
    let index = if forward {
      (start + step) % count
    } else {
      (start - step + count) % count
    }
    if self.enabled(index) {
      self.focus(index)
      return
    }
  }
}

///|
fn ListNavigation::find(
  self : ListNavigation,
  prefix : String,
  start : Int32,
) -> Int32? {
  let count = self.entries.length()
  for step in 0..<count {
    let index = (start + step) % count
    if self.enabled(index) &&
      self.labels[index].get().to_lower().has_prefix(prefix) {
      return Some(index)
    }
  }
  None
}

///|
fn ListNavigation::search(self : ListNavigation, text : String) -> Bool {
  guard !text.is_empty() && !self.scope.is_disposed() else { return false }
  let now = self.host.map(host => host.now()).unwrap_or(0.0)
  let text = text.to_lower()
  let previous = if now - self.last_input <= 700.0 { self.prefix } else { "" }
  self.last_input = now
  let repeated = previous == text
  let prefix = if repeated { text } else { previous + text }
  let start = self.active.unwrap_or(-1)
  let next = self.find(
    prefix,
    if previous.is_empty() || repeated {
      start + 1
    } else {
      start.max(0)
    },
  )
  self.prefix = prefix
  if next is Some(index) {
    self.focus(index)
  } else if self.find(text, start + 1) is Some(index) {
    self.prefix = text
    self.focus(index)
  } else {
    self.prefix = ""
  }
  true
}

///|
fn list_navigation_event(event : @foundation.KeyEvent) -> Bool {
  !event.modifiers.control &&
  !event.modifiers.alt &&
  !event.modifiers.meta &&
  !event.modifiers.shift
}
