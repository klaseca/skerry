///|
// fn menu_test_nodes(root : @runtime.UiRoot) -> Array[@diagnostics.NodeSnapshot] {
//   root.paint(StyleRecorder(), size=Size(width=640.0, height=480.0))
//   root.snapshot().unwrap().tree.nodes
//   .iter()
//   .filter(node => node.component_name == "MenuItem")
//   .to_array()
// }

///|
// fn menu_test_active(root : @runtime.UiRoot) -> Int32? {
//   for index, node in menu_test_nodes(root) {
//     if node.state.focused {
//       return Some(index)
//     }
//   }
//   None
// }

///|
// test "shared menu descriptions keep submenu sessions independent" {
//   let label = @reactive.signal("Run")
//   let actions = Ref(0)
//   let items = [
//     @legacy.MenuItem::separator(),
//     @legacy.MenuItem::submenu("More", [
//       @legacy.MenuItem::separator(),
//       @legacy.MenuItem(label, on_select=fn() { actions.val += 1 }),
//       @legacy.MenuItem::separator(),
//     ]),
//     @legacy.MenuItem::separator(),
//   ]
//   let build = fn() { @legacy.menu(@controls.button("Actions"), items) }
//   let first = @fixture.mount(
//     build,
//     text_layout_system=test_text_layout_system(),
//   )
//   defer first.dispose()
//   let second = @fixture.mount(
//     build,
//     text_layout_system=test_text_layout_system(),
//   )
//   defer second.dispose()
//   for root in [first, second] {
//     assert_true(root.key_down(test_key_event(KeyTab)))
//     assert_true(root.key_down(test_key_event(KeyEnter)))
//     assert_eq(menu_test_nodes(root).length(), 1)
//     assert_true(root.key_down(test_key_event(KeyArrowRight)))
//     assert_eq(root.view().overlay_targets().length(), 2)
//     assert_eq(menu_test_active(root), Some(1))
//   }
//   assert_true(first.key_down(test_key_event(KeyArrowLeft)))
//   assert_eq(first.view().overlay_targets().length(), 1)
//   assert_eq(second.view().overlay_targets().length(), 2)
//   assert_true(first.key_down(test_key_event(KeyEscape)))
//   assert_true(first.view().overlay_targets().is_empty())
//   label.set("Updated")
//   let recorder = StyleRecorder()
//   second.paint(recorder, size=Size(width=640.0, height=480.0))
//   assert_true(recorder.text.any(run => run.text == "Updated"))
//   assert_true(second.key_down(test_key_event(KeyEnter)))
//   assert_eq(actions.val, 1)
//   assert_true(second.view().overlay_targets().is_empty())
//   assert_true(first.key_down(test_key_event(KeyEnter)))
//   assert_eq(first.view().overlay_targets().length(), 1)
//   assert_eq(menu_test_nodes(first).length(), 1)
//   assert_true(first.key_down(test_key_event(KeyArrowRight)))
//   assert_eq(first.view().overlay_targets().length(), 2)
//   assert_true(second.view().overlay_targets().is_empty())
// }

///|
// test "empty submenus are unavailable and separators do not participate in navigation" {
//   let reads = Ref(0)
//   let actions = Ref(0)
//   let unavailable = @reactive.bind(fn() {
//     reads.val += 1
//     false
//   })
//   let root = @fixture.mount(
//     fn() {
//       @legacy.menu(@controls.button("Actions"), [
//         @legacy.MenuItem::separator(),
//         @legacy.MenuItem::submenu("Empty", [], disabled=unavailable),
//         @legacy.MenuItem::separator(),
//         @legacy.MenuItem("Run", on_select=fn() { actions.val += 1 }),
//         @legacy.MenuItem::separator(),
//       ])
//     },
//     text_layout_system=test_text_layout_system(),
//   )
//   defer root.dispose()
//   assert_eq(reads.val, 0)
//   assert_true(root.key_down(test_key_event(KeyTab)))
//   assert_true(root.key_down(test_key_event(KeyArrowDown)))
//   let entries = menu_test_nodes(root)
//   assert_eq(entries.length(), 2)
//   assert_true(entries[0].state.disabled)
//   assert_eq(menu_test_active(root), Some(1))
//   assert_true(root.key_down(test_key_event(KeyHome)))
//   assert_eq(menu_test_active(root), Some(1))
//   assert_true(root.text_input("e"))
//   assert_eq(menu_test_active(root), Some(1))
//   assert_true(root.key_down(test_key_event(KeyArrowRight)))
//   assert_eq(root.view().overlay_targets().length(), 1)
//   assert_true(root.key_down(test_key_event(KeyEnter)))
//   assert_eq(actions.val, 1)
//   assert_true(root.view().overlay_targets().is_empty())
//   assert_eq(reads.val, 0)
// }

///|
// test "menu owns open state and keyboard navigation activates one command" {
//   let actions : Array[String] = []
//   let root = @fixture.mount(
//     fn() {
//       @legacy.menu(@controls.button("Actions"), [
//         @legacy.MenuItem("Blocked", disabled=true, on_select=fn() {
//           actions.push("blocked")
//         }),
//         @legacy.MenuItem::separator(),
//         @legacy.MenuItem("Alpha", on_select=fn() { actions.push("alpha") }),
//         @legacy.MenuItem("Beta", on_select=fn() { actions.push("beta") }),
//       ])
//     },
//     text_layout_system=test_text_layout_system(),
//   )
//   defer root.dispose()
//   assert_true(root.key_down(test_key_event(KeyTab)))
//   assert_true(root.key_down(test_key_event(KeyArrowUp)))
//   assert_eq(menu_test_active(root), Some(2))
//   assert_true(root.key_down(test_key_event(KeyArrowDown)))
//   assert_eq(menu_test_active(root), Some(1))
//   assert_true(root.key_down(test_key_event(KeyEnd)))
//   assert_eq(menu_test_active(root), Some(2))
//   assert_true(root.key_down(test_key_event(KeyHome)))
//   assert_eq(menu_test_active(root), Some(1))
//   assert_true(root.key_down(@foundation.KeyEvent(key=KeySpace, repeat=true)))
//   assert_true(actions.is_empty())
//   assert_true(root.key_down(test_key_event(KeySpace)))
//   assert_eq(actions, ["alpha"])
//   assert_true(root.view().overlay_targets().is_empty())
//   root.paint(StyleRecorder(), size=Size(width=640.0, height=480.0))
//   assert_eq(
//     root.snapshot().unwrap().focused_node_id,
//     root.view().node_id_at_path([0]),
//   )
//   assert_true(root.key_down(test_key_event(KeyEnter)))
//   assert_eq(menu_test_active(root), Some(1))
// }

///|
// test "menu preserves anchor actions and allows opening and closing to be prevented" {
//   let open = @reactive.signal(false)
//   let prevent = Ref(true)
//   let clicks = Ref(0)
//   let actions = Ref(0)
//   let root = @fixture.mount(
//     fn() {
//       @legacy.menu(
//         @controls.button("Actions").on_click(fn() { clicks.val += 1 }),
//         [@legacy.MenuItem("Run", on_select=fn() { actions.val += 1 })],
//         open~,
//         on_change=fn(event) { if prevent.val { event.prevent_default() } },
//       )
//     },
//     text_layout_system=test_text_layout_system(),
//   )
//   defer root.dispose()
//   assert_true(root.key_down(test_key_event(KeyTab)))
//   assert_true(root.key_down(test_key_event(KeyEnter)))
//   assert_eq(clicks.val, 1)
//   assert_false(open.peek())
//   prevent.val = false
//   assert_true(root.key_down(test_key_event(KeyEnter)))
//   assert_eq(clicks.val, 2)
//   assert_true(open.peek())
//   prevent.val = true
//   assert_true(root.key_down(test_key_event(KeyEscape)))
//   assert_true(open.peek())
//   prevent.val = false
//   assert_true(root.key_down(test_key_event(KeyEnter)))
//   assert_eq(actions.val, 1)
//   assert_false(open.peek())
// }

///|
// test "menu submenus navigate independently and a nested command closes every level" {
//   let actions = Ref(0)
//   let root = @fixture.mount(
//     fn() {
//       @legacy.menu(@controls.button("Actions"), [
//         @legacy.MenuItem::submenu("More", [
//           @legacy.MenuItem("First", on_select=fn() { () }),
//           @legacy.MenuItem::submenu("Export", [
//             @legacy.MenuItem("File", on_select=fn() { actions.val += 1 }),
//           ]),
//         ]),
//         @legacy.MenuItem("Last", on_select=fn() { () }),
//       ])
//     },
//     text_layout_system=test_text_layout_system(),
//   )
//   defer root.dispose()
//   assert_true(root.key_down(test_key_event(KeyTab)))
//   assert_true(root.key_down(test_key_event(KeyArrowDown)))
//   assert_eq(menu_test_active(root), Some(0))
//   assert_true(root.key_down(test_key_event(KeyArrowRight)))
//   assert_eq(root.view().overlay_targets().length(), 2)
//   assert_eq(menu_test_active(root), Some(1))
//   assert_true(root.key_down(test_key_event(KeyArrowLeft)))
//   assert_eq(root.view().overlay_targets().length(), 1)
//   assert_eq(menu_test_active(root), Some(0))
//   assert_true(root.key_down(test_key_event(KeyArrowRight)))
//   assert_true(root.key_down(test_key_event(KeyEnd)))
//   assert_true(root.key_down(test_key_event(KeyArrowRight)))
//   assert_eq(root.view().overlay_targets().length(), 3)
//   assert_true(root.key_down(test_key_event(KeyEnter)))
//   assert_eq(actions.val, 1)
//   assert_true(root.view().overlay_targets().is_empty())
// }

///|
// test "menu typeahead uses reactive labels and skips unavailable commands" {
//   let label = @reactive.signal("Apricot")
//   let blocked = @reactive.signal(false)
//   let reads = Ref(0)
//   let now = Ref(0.0)
//   let root = @fixture.mount(
//     fn() {
//       @legacy.menu(@controls.button("Actions"), [
//         @legacy.MenuItem("Apple", on_select=fn() { () }),
//         @legacy.MenuItem(
//           label,
//           on_select=fn() { () },
//           disabled=@reactive.bind(fn() {
//             reads.val += 1
//             blocked.get()
//           }),
//         ),
//         @legacy.MenuItem("Banana", on_select=fn() { () }),
//       ])
//     },
//     clock=fn() { now.val },
//     text_layout_system=test_text_layout_system(),
//   )
//   defer root.dispose()
//   assert_eq(reads.val, 0)
//   assert_true(root.key_down(test_key_event(KeyTab)))
//   assert_true(root.key_down(test_key_event(KeyEnter)))
//   assert_eq(reads.val, 1)
//   assert_true(root.text_input("a"))
//   assert_eq(menu_test_active(root), Some(1))
//   assert_true(root.text_input("a"))
//   assert_eq(menu_test_active(root), Some(0))
//   label.set("Blueberry")
//   now.val = 1000.0
//   assert_true(root.text_input("b"))
//   assert_eq(menu_test_active(root), Some(1))
//   blocked.set(true)
//   assert_eq(menu_test_active(root), Some(2))
//   assert_true(root.key_down(test_key_event(KeyEscape)))
//   let before = reads.val
//   blocked.set(false)
//   label.set("Updated")
//   assert_eq(reads.val, before)
//   assert_true(root.key_down(test_key_event(KeyEnter)))
//   let recorder = StyleRecorder()
//   root.paint(recorder, size=Size(width=640.0, height=480.0))
//   assert_true(recorder.text.any(run => run.text == "Updated"))
//   assert_eq(reads.val, before + 1)
// }

///|
// test "menu hover opens a submenu and focusing a sibling closes it" {
//   let root = @fixture.mount(
//     fn() {
//       @legacy.menu(@controls.button("Actions"), [
//         @legacy.MenuItem::submenu("More", [
//           @legacy.MenuItem("Nested", on_select=fn() { () }),
//         ]),
//         @legacy.MenuItem("Last", on_select=fn() { () }),
//       ])
//     },
//     text_layout_system=test_text_layout_system(),
//   )
//   defer root.dispose()
//   assert_true(root.key_down(test_key_event(KeyTab)))
//   assert_true(root.key_down(test_key_event(KeyEnter)))
//   let size = @foundation.Size(width=640.0, height=480.0)
//   let entry = menu_test_nodes(root)[0]
//   ignore(
//     root.pointer_move(
//       size~,
//       point=Point(x=entry.frame.origin.x + 10.0, y=entry.frame.origin.y + 10.0),
//     ),
//   )
//   assert_eq(root.view().overlay_targets().length(), 2)
//   let sibling = menu_test_nodes(root).last().unwrap()
//   ignore(
//     root.pointer_move(
//       size~,
//       point=Point(
//         x=sibling.frame.origin.x + 10.0,
//         y=sibling.frame.origin.y + 10.0,
//       ),
//     ),
//   )
//   assert_eq(root.view().overlay_targets().length(), 1)
//   assert_eq(menu_test_active(root), Some(1))
// }

///|
// test "outside press closes the full menu chain and consumes the background click" {
//   let background = Ref(0)
//   let open = @reactive.signal(true)
//   let root = @fixture.mount(
//     fn() {
//       @elements.stack([
//         @controls.button("Background")
//         .on_click(fn() { background.val += 1 })
//         .style(@style.FlexStyle().width(640.0).height(480.0))
//         .build(),
//         @legacy.menu(
//           @controls.button("Actions"),
//           [
//             @legacy.MenuItem::submenu("More", [
//               @legacy.MenuItem("Nested", on_select=fn() { () }),
//             ]),
//           ],
//           open~,
//         ),
//       ])
//     },
//     text_layout_system=test_text_layout_system(),
//   )
//   defer root.dispose()
//   assert_true(root.key_down(test_key_event(KeyArrowRight)))
//   assert_eq(root.view().overlay_targets().length(), 2)
//   assert_true(
//     root.pointer_down(
//       size=Size(width=640.0, height=480.0),
//       point=Point(x=620.0, y=460.0),
//     ),
//   )
//   assert_true(root.view().overlay_targets().is_empty())
//   assert_eq(background.val, 0)
//   assert_true(
//     root.click_at(
//       size=Size(width=640.0, height=480.0),
//       point=Point(x=620.0, y=460.0),
//     ),
//   )
//   assert_eq(background.val, 1)
// }

///|
// test "menu click invokes a command once and a handler may reopen a fresh session" {
//   let open = @reactive.signal(false)
//   let calls = Ref(0)
//   let root = @fixture.mount(
//     fn() {
//       @legacy.menu(
//         @controls.button("Actions"),
//         [
//           @legacy.MenuItem("Run", on_select=fn() {
//             calls.val += 1
//             open.set(false)
//             open.set(true)
//           }),
//         ],
//         open~,
//       )
//     },
//     text_layout_system=test_text_layout_system(),
//   )
//   defer root.dispose()
//   assert_true(root.key_down(test_key_event(KeyTab)))
//   assert_true(root.key_down(test_key_event(KeyEnter)))
//   let entry = menu_test_nodes(root)[0]
//   let size = @foundation.Size(width=640.0, height=480.0)
//   let point = @foundation.Point(
//     x=entry.frame.origin.x + 10.0,
//     y=entry.frame.origin.y + 10.0,
//   )
//   assert_true(root.pointer_down(size~, point~))
//   assert_true(root.pointer_up(size~, point~))
//   assert_eq(calls.val, 1)
//   assert_true(open.peek())
//   assert_eq(root.view().overlay_targets().length(), 1)
//   assert_true(menu_test_nodes(root)[0].id != entry.id)
// }

///|
// test "menu opening cannot finish after its handler disables the anchor" {
//   let open = @reactive.signal(false)
//   let blocked = @reactive.signal(false)
//   let root = @fixture.mount(
//     fn() {
//       @legacy.menu(
//         @controls.button("Actions"),
//         [@legacy.MenuItem("Run", on_select=fn() { () })],
//         open~,
//         disabled=blocked,
//         on_change=fn(event) { if event.value { blocked.set(true) } },
//       )
//     },
//     text_layout_system=test_text_layout_system(),
//   )
//   defer root.dispose()
//   assert_true(root.key_down(test_key_event(KeyTab)))
//   assert_true(root.key_down(test_key_event(KeyArrowDown)))
//   assert_false(open.peek())
//   assert_true(root.view().overlay_targets().is_empty())
// }

///|
// test "menu keyboard navigation reveals commands in a long scrolling surface" {
//   let root = @fixture.mount(
//     fn() {
//       @legacy.menu(
//         @controls.button("Actions"),
//         Array::makei(60, index => {
//           @legacy.MenuItem(index.to_string(), on_select=fn() { () })
//         }),
//       )
//     },
//     text_layout_system=test_text_layout_system(),
//   )
//   defer root.dispose()
//   assert_true(root.key_down(test_key_event(KeyTab)))
//   assert_true(root.key_down(test_key_event(KeyEnter)))
//   assert_true(root.key_down(test_key_event(KeyEnd)))
//   assert_eq(menu_test_active(root), Some(59))
//   let last = menu_test_nodes(root).last().unwrap()
//   assert_true(last.frame.origin.y >= last.clip.origin.y)
//   assert_true(
//     last.frame.origin.y + last.frame.size.height <=
//     last.clip.origin.y + last.clip.size.height,
//   )
//   assert_true(root.key_down(test_key_event(KeyHome)))
//   let first = menu_test_nodes(root)[0]
//   assert_true(first.frame.origin.y >= first.clip.origin.y)
// }

///|
// test "menu styles project theme and local parts and disabled anchors block opening" {
//   let blocked = @reactive.signal(true)
//   let open = @reactive.signal(false)
//   let root = @runtime.mount(
//     fn() {
//       @elements.style_scope(
//         styles=@style.Styles().add(
//           @legacy.MenuStyle()
//           .surface(@style.BoxStyle().padding(@foundation.Insets::all(10.0)))
//           .item(
//             @legacy.ListItemStyle().label(
//               @elements.TextStyle().font(
//                 @foundation.FontSpec::default().size(22.0),
//               ),
//             ),
//           ),
//         ),
//         fn() {
//           @legacy.menu(
//             @controls.button("Actions"),
//             [@legacy.MenuItem("Command", on_select=fn() { () })],
//             open~,
//             disabled=blocked,
//             style=@legacy.MenuStyle().surface(
//               @style.BoxStyle().padding(@foundation.Insets::all(6.0)),
//             ),
//           )
//         },
//       )
//     },
//     text_layout_system=test_text_layout_system(),
//   )
//   defer root.dispose()
//   assert_false(root.key_down(test_key_event(KeyTab)))
//   assert_false(open.peek())
//   blocked.set(false)
//   assert_true(root.key_down(test_key_event(KeyTab)))
//   assert_true(root.key_down(test_key_event(KeyEnter)))
//   let entries = menu_test_nodes(root)
//   assert_eq(entries[0].computed_style.unwrap().font.unwrap().point_size(), 22.0)
//   let list = root.snapshot().unwrap().tree.nodes
//     .iter()
//     .find_first(node => {
//       node.components.any(component => component.name == "MenuList")
//     })
//     .unwrap()
//   assert_eq(list.padding.top, 6.0)
//   assert_eq(list.padding.left, 6.0)
//   assert_eq(list.padding.bottom, 6.0)
//   assert_eq(list.padding.right, 6.0)
// }

///|
// test "mouse opening leaves menu items unhighlighted until pointer or keyboard navigation" {
//   let calls = Ref(0)
//   let root = @fixture.mount(
//     fn() {
//       @legacy.menu(@controls.button("Actions"), [
//         @legacy.MenuItem("First", on_select=fn() { calls.val += 1 }),
//         @legacy.MenuItem("Second", on_select=fn() { () }),
//       ])
//     },
//     text_layout_system=test_text_layout_system(),
//   )
//   defer root.dispose()
//   let size = @foundation.Size(width=640.0, height=480.0)
//   assert_true(root.pointer_down(size~, point=Point(x=10.0, y=10.0)))
//   assert_true(root.pointer_up(size~, point=Point(x=10.0, y=10.0)))
//   let entries = menu_test_nodes(root)
//   let background = entries[1].computed_style.unwrap().background
//   assert_eq(entries[0].computed_style.unwrap().background, background)
//   let list = root.snapshot().unwrap().tree.nodes
//     .iter()
//     .find_first(node => {
//       node.components.any(component => component.name == "MenuList")
//     })
//     .unwrap()
//   assert_eq(list.padding.left, list.padding.right)
//   assert_true(list.scroll.unwrap().scrollbar is None)
//   assert_true(root.key_down(test_key_event(KeyArrowDown)))
//   assert_eq(menu_test_active(root), Some(0))
//   assert_true(
//     menu_test_nodes(root)[0].computed_style.unwrap().background != background,
//   )
//   assert_true(root.key_down(test_key_event(KeyEnter)))
//   assert_eq(calls.val, 1)
//   assert_true(root.view().overlay_targets().is_empty())
// }

///|
// test "hover submenu stays open inside its branch and closes when the pointer leaves" {
//   let root = @fixture.mount(
//     fn() {
//       @legacy.menu(@controls.button("Actions"), [
//         @legacy.MenuItem::submenu("More", [
//           @legacy.MenuItem("First", on_select=fn() { () }),
//           @legacy.MenuItem("Second", on_select=fn() { () }),
//         ]),
//         @legacy.MenuItem("Last", on_select=fn() { () }),
//       ])
//     },
//     text_layout_system=test_text_layout_system(),
//   )
//   defer root.dispose()
//   let size = @foundation.Size(width=640.0, height=480.0)
//   assert_true(root.click_at(size~, point=Point(x=10.0, y=10.0)))
//   let parent = menu_test_nodes(root)[0]
//   let parent_point = @foundation.Point(
//     x=parent.frame.origin.x + 10.0,
//     y=parent.frame.origin.y + 10.0,
//   )
//   ignore(root.pointer_move(size~, point=parent_point))
//   assert_eq(root.view().overlay_targets().length(), 2)
//   let entries = menu_test_nodes(root)
//   assert_eq(
//     entries[1].computed_style.unwrap().background,
//     entries[2].computed_style.unwrap().background,
//   )
//   let child = entries[2]
//   ignore(
//     root.pointer_move(
//       size~,
//       point=Point(x=child.frame.origin.x + 10.0, y=child.frame.origin.y + 10.0),
//     ),
//   )
//   assert_eq(root.view().overlay_targets().length(), 2)
//   ignore(root.pointer_move(size~, point=parent_point))
//   assert_eq(root.view().overlay_targets().length(), 2)
//   ignore(root.pointer_move(size~, point=Point(x=620.0, y=460.0)))
//   assert_eq(root.view().overlay_targets().length(), 1)
//   let entries = menu_test_nodes(root)
//   assert_eq(
//     entries[0].computed_style.unwrap().background,
//     entries[1].computed_style.unwrap().background,
//   )
//   ignore(root.pointer_move(size~, point=parent_point))
//   assert_eq(root.view().overlay_targets().length(), 2)
//   root.pointer_leave()
//   assert_eq(root.view().overlay_targets().length(), 1)
// }

///|
// test "long menus keep text and submenu indicators clear of the overlay scrollbar" {
//   let root = @fixture.mount(
//     fn() {
//       @legacy.menu(
//         @controls.button("Actions"),
//         Array::makei(40, index => {
//           @legacy.MenuItem::submenu("Menu \{index}", [
//             @legacy.MenuItem("Nested", on_select=fn() { () }),
//           ])
//         }),
//         open=@reactive.signal(true),
//       )
//     },
//     text_layout_system=test_text_layout_system(),
//   )
//   defer root.dispose()
//   let recorder = StyleRecorder()
//   root.paint(recorder, size=Size(width=640.0, height=480.0))
//   let list = root.snapshot().unwrap().tree.nodes
//     .iter()
//     .find_first(node => {
//       node.components.any(component => component.name == "MenuList")
//     })
//     .unwrap()
//   let bar = list.scroll.unwrap().scrollbar.unwrap()
//   let entry = menu_test_nodes(root)[0]
//   assert_true(
//     entry.frame.origin.x + entry.frame.size.width - entry.padding.right <=
//     bar.track.origin.x,
//   )
//   assert_eq(list.padding.right, list.padding.left)
// }
