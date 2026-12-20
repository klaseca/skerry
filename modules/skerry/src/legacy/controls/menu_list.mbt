///|
priv struct MenuSession {
  navigation : ListNavigation
  keyboard : Ref[Bool]
  style : MenuStyle
  close : () -> Unit
  close_all : () -> Unit
  mut child : (Int32, @reactive.Signal[Bool])?
}

///|
fn MenuSession::close_child(self : MenuSession) -> Unit {
  let child = self.child
  self.child = None
  if child is Some((_, open)) {
    open.set(false)
  }
}

///|
fn MenuSession::focused(self : MenuSession, index : Int32) -> Unit {
  if self.navigation.active != Some(index) {
    self.close_child()
  }
  self.navigation.active = Some(index)
}

///|
fn MenuSession::leave(self : MenuSession, index : Int32) -> Unit {
  if self.child.map(child => child.0) == Some(index) {
    self.close_child()
  }
  if !self.keyboard.val && self.navigation.active == Some(index) {
    self.navigation.active = None
    self.invalidate()
  }
}

///|
fn MenuSession::invalidate(self : MenuSession) -> Unit {
  if self.navigation.host is Some(host) {
    host.invalidate_paint()
  }
}

///|
fn MenuSession::keyboard_mode(self : MenuSession, keyboard : Bool) -> Unit {
  if self.keyboard.val != keyboard {
    self.keyboard.val = keyboard
    self.invalidate()
  }
}

///|
fn MenuSession::open_child(
  self : MenuSession,
  index : Int32,
  open : @reactive.Signal[Bool],
) -> Unit {
  guard self.navigation.enabled(index) else { return }
  if self.child.map(child => child.0) != Some(index) {
    self.close_child()
  }
  guard !self.navigation.scope.is_disposed() else { return }
  self.child = Some((index, open))
  open.set(true)
}

///|
fn menu_list(
  items : Array[MenuItem],
  style : MenuStyle,
  close : () -> Unit,
  close_all : () -> Unit,
  keyboard : Ref[Bool],
  last~ : Bool = false,
) -> @view.View {
  let navigation = ListNavigation()
  let session : MenuSession = {
    navigation,
    keyboard,
    style,
    close,
    close_all,
    child: None,
  }
  @reactive.on_cleanup(fn() { session.child = None })
  let children = items.map(item => item.entry.build(session))
  let list = @elements.column(
    children,
    style=@elements.FlexStyle().spacing(0.0).align_items(Stretch),
  ).focus_group(fn() {
    let preferred = match navigation.active {
      Some(index) if navigation.enabled(index) => Some(index)
      _ => navigation.edge(last~)
    }
    preferred.bind(index => navigation.entries[index].node_id_at_path([]))
  })
  @elements.scroll_view(
    list,
    style=@style.BoxStyle()
      .min_width(180.0)
      .max_height(320.0)
      .padding(@foundation.Insets::all(4.0))
      .background(@style.control_surface_token)
      .stroke(@style.border_token)
      .radius(6.0)
      .merge(style.select(s => s.surface)),
  ).component("MenuList")
}
