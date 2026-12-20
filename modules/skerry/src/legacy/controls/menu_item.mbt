///|
priv trait MenuEntry {
  fn build(Self, MenuSession) -> @view.View
}

///|
/// A reusable menu entry. Label and disabled sources are applied per open
/// session. Commands run once on activation and close the whole menu.
/// Sharing descriptions between menus does not share navigation or visibility.
pub struct MenuItem {
  priv entry : &MenuEntry
}

///|
priv struct MenuCommand {
  label : @reactive.Binding[String]
  disabled : @reactive.Binding[Bool]
  on_select : () -> Unit
}

///|
pub fn MenuItem::MenuItem(
  label : &@value.StringValue,
  on_select~ : () -> Unit,
  disabled~ : &@value.BoolValue = false,
) -> MenuItem {
  {
    entry: MenuCommand::{
      label: label.to_binding(),
      disabled: disabled.to_binding(),
      on_select,
    },
  }
}

///|
impl MenuEntry for MenuCommand with fn build(self, session) {
  let (index, row) = session.row(self.label, self.disabled, on_activate=fn(_) {
    (self.on_select)()
    (session.close_all)()
  })
  row.on_hover(fn(hovered) { if !hovered { session.leave(index) } })
}

///|
priv struct MenuSubmenu {
  label : @reactive.Binding[String]
  disabled : @reactive.Binding[Bool]
  items : Array[MenuItem]
}

///|
pub fn MenuItem::submenu(
  label : &@value.StringValue,
  items : ArrayView[MenuItem],
  disabled~ : &@value.BoolValue = false,
) -> MenuItem {
  {
    entry: MenuSubmenu::{
      label: label.to_binding(),
      disabled: if items.is_empty() {
        @reactive.val(true)
      } else {
        disabled.to_binding()
      },
      items: items.to_owned(),
    },
  }
}

///|
impl MenuEntry for MenuSubmenu with fn build(self, session) {
  let open = @reactive.signal(false)
  let expand = fn(index) { session.open_child(index, open) }
  let (index, row) = session.row(
    self.label,
    self.disabled,
    on_activate=expand,
    on_expand=expand,
    expanded=fn() { open.peek() },
  )
  @view.popup(
    row,
    open~,
    trigger=Manual,
    placement=RightStart,
    gap=0.0,
    on_change=fn(event) {
      if !event.value {
        (session.close_all)()
        event.prevent_default()
      }
    },
    fn(_) {
      menu_list(
        self.items,
        session.style,
        fn() { open.set(false) },
        session.close_all,
        session.keyboard,
      )
    },
  )
  .component("Submenu")
  .on_hover(fn(hovered) { if !hovered { session.leave(index) } })
}

///|
priv struct MenuSeparator {}

///|
pub fn MenuItem::separator() -> MenuItem {
  { entry: MenuSeparator::{ }, }
}

///|
impl MenuEntry for MenuSeparator with fn build(_self, session) {
  @elements.column(
    [
      @elements.box(
        style=@style.BoxStyle()
          .height(1.0)
          .shrink(0.0)
          .background(@style.border_token)
          .merge(session.style.select(s => s.separator)),
      ),
    ],
    style=@elements.FlexStyle()
      .shrink(0.0)
      .padding(@foundation.Insets::all(4.0)),
  ).component("MenuSeparator")
}
