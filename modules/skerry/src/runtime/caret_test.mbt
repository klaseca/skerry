///|
// test "caret blink changes only caret bounds without layout or text measurement" {
//   let now = Ref(0.0)
//   let root = @fixture.mount(
//     () => @legacy.text_input(value=@reactive.signal("abc")),
//     text_layout_system=test_text_layout_system(),
//     clock=() => now.val,
//   )
//   defer root.dispose()
//   let size = @foundation.Size(width=200.0, height=40.0)
//   ignore(root.record_scene(size~))
//   assert_eq(root.next_action_delay(), None)
//   assert_true(root.key_down(test_key_event(KeyTab)))
//   let visible = root.record_scene(size~)
//   let before = root.frame_stats()
//   assert_eq(root.next_action_delay(), Some(500))
//   now.val = 499.0
//   root.drain_actions()
//   assert_false(root.needs_frame())
//   assert_eq(root.next_action_delay(), Some(1))
//   now.val = 500.0
//   root.drain_actions()
//   assert_eq(root.dirty(), NeedsPaint)
//   let hidden = root.record_scene(size~)
//   let damage = hidden.damage(visible).unwrap()
//   assert_eq(damage.size.width, 1.0)
//   assert_true(damage.size.height > 0.0 && damage.size.height <= 24.0)
//   assert_eq(root.frame_stats().layout_count, before.layout_count)
//   assert_eq(root.frame_stats().text_measure_count, before.text_measure_count)
//   assert_eq(root.next_action_delay(), Some(500))
//   now.val = 1000.0
//   root.drain_actions()
//   let shown = root.record_scene(size~)
//   assert_eq(shown.damage(visible), None)
//   assert_eq(shown.damage(hidden), Some(damage))
//   // A late timer flips once, then waits a full period rather than catching up.
//   now.val = 5000.0
//   root.drain_actions()
//   assert_eq(root.next_action_delay(), Some(500))
//   assert_eq(root.record_scene(size~).damage(hidden), None)
//   root.focus_lost()
//   ignore(root.record_scene(size~))
//   assert_eq(root.next_action_delay(), None)
//   now.val = 10000.0
//   root.drain_actions()
//   assert_false(root.needs_frame())
// }

///|
// test "editing navigation and no-op navigation restart visible caret for a full period" {
//   let now = Ref(0.0)
//   let value = @reactive.signal("abc")
//   let root = @fixture.mount(
//     () => @legacy.text_input(value~),
//     text_layout_system=test_text_layout_system(),
//     clock=() => now.val,
//   )
//   defer root.dispose()
//   let size = @foundation.Size(width=200.0, height=40.0)
//   assert_true(root.key_down(test_key_event(KeyTab)))
//   ignore(root.record_scene(size~))
//   now.val = 500.0
//   root.drain_actions()
//   ignore(root.record_scene(size~))
//   now.val = 650.0
//   assert_true(root.key_down(test_key_event(KeyHome)))
//   let at_start = root.record_scene(size~)
//   // The queued timer is reused; its early wake must not hide the caret.
//   assert_eq(root.next_action_delay(), Some(350))
//   now.val = 1000.0
//   root.drain_actions()
//   assert_false(root.needs_frame())
//   assert_eq(root.next_action_delay(), Some(150))
//   now.val = 1149.0
//   root.drain_actions()
//   assert_false(root.needs_frame())
//   now.val = 1150.0
//   root.drain_actions()
//   let hidden = root.record_scene(size~)
//   assert_eq(hidden.damage(at_start).unwrap().size.width, 1.0)
//   now.val = 1200.0
//   // At the start, Left changes no signal, but still reveals/restarts the caret.
//   assert_true(root.key_down(test_key_event(KeyArrowLeft)))
//   assert_eq(root.record_scene(size~).damage(at_start), None)
//   assert_eq(root.next_action_delay(), Some(450))
//   now.val = 1700.0
//   root.drain_actions()
//   ignore(root.record_scene(size~))
//   now.val = 1720.0
//   assert_true(root.text_input("x"))
//   assert_eq(value.peek(), "xabc")
//   let after_edit = root.record_scene(size~)
//   assert_eq(root.next_action_delay(), Some(480))
//   now.val = 2219.0
//   root.drain_actions()
//   assert_false(root.needs_frame())
//   now.val = 2220.0
//   root.drain_actions()
//   assert_eq(
//     root.record_scene(size~).damage(after_edit).unwrap().size.width,
//     1.0,
//   )
//   now.val = 2250.0
//   value.set("")
//   let external_edit = root.record_scene(size~)
//   assert_eq(root.next_action_delay(), Some(470))
//   now.val = 2750.0
//   root.drain_actions()
//   assert_eq(
//     root.record_scene(size~).damage(external_edit).unwrap().size.width,
//     1.0,
//   )
// }

///|
// test "selection dragging and disabled input do not leave a blinking timer" {
//   let now = Ref(0.0)
//   let disabled = @reactive.signal(false)
//   let root = @fixture.mount(
//     () => @legacy.text_input(value=@reactive.signal("abc"), disabled~),
//     text_layout_system=test_text_layout_system(),
//     clock=() => now.val,
//   )
//   defer root.dispose()
//   let size = @foundation.Size(width=200.0, height=40.0)
//   assert_true(root.key_down(test_key_event(KeyTab)))
//   let visible = root.record_scene(size~)
//   assert_true(root.key_down(test_shift_key_event(KeyHome)))
//   assert_eq(root.copy_text(), Some("abc"))
//   assert_eq(root.next_action_delay(), None)
//   ignore(root.record_scene(size~))
//   now.val = 1000.0
//   root.drain_actions()
//   assert_false(root.needs_frame())
//   assert_true(root.key_down(test_key_event(KeyArrowRight)))
//   assert_eq(root.record_scene(size~).damage(visible), None)
//   assert_eq(root.next_action_delay(), Some(500))
//   assert_true(root.pointer_down(size~, point=@foundation.Point(x=11.0, y=20.0)))
//   assert_eq(root.next_action_delay(), None)
//   assert_true(root.pointer_move(size~, point=@foundation.Point(x=31.0, y=20.0)))
//   assert_true(root.pointer_up(size~, point=@foundation.Point(x=31.0, y=20.0)))
//   assert_true(root.copy_text() is Some(_))
//   assert_eq(root.next_action_delay(), None)
//   assert_true(root.key_down(test_key_event(KeyArrowRight)))
//   assert_eq(root.next_action_delay(), Some(500))
//   disabled.set(true)
//   assert_eq(root.next_action_delay(), None)
//   ignore(root.record_scene(size~))
//   now.val = 10000.0
//   root.drain_actions()
//   assert_false(root.needs_frame())
//   disabled.set(false)
//   ignore(root.record_scene(size~))
//   assert_eq(root.next_action_delay(), None)
// }

///|
// test "moving focus replaces the timer and detaching or disposing releases it" {
//   let now = Ref(0.0)
//   let shown = @reactive.signal(true)
//   let value = @reactive.signal("abc")
//   let root = @runtime.mount(
//     () => {
//       @elements.show(() => shown.get(), () => {
//         @elements.column([
//           @legacy.text_input(value~),
//           @legacy.text_input(value~),
//         ])
//       })
//     },
//     text_layout_system=test_text_layout_system(),
//     clock=() => now.val,
//   )
//   let size = @foundation.Size(width=200.0, height=80.0)
//   assert_true(root.key_down(test_key_event(KeyTab)))
//   ignore(root.record_scene(size~))
//   now.val = 300.0
//   assert_true(root.key_down(test_key_event(KeyTab)))
//   let second = root.record_scene(size~)
//   assert_eq(root.next_action_delay(), Some(500))
//   now.val = 500.0
//   root.drain_actions()
//   assert_false(root.needs_frame())
//   assert_eq(root.next_action_delay(), Some(300))
//   now.val = 800.0
//   root.drain_actions()
//   let damage = root.record_scene(size~).damage(second).unwrap()
//   assert_eq(damage.size.width, 1.0)
//   assert_true(damage.origin.y >= 40.0)
//   shown.set(false)
//   ignore(root.record_scene(size~))
//   assert_eq(root.next_action_delay(), None)
//   now.val = 5000.0
//   root.drain_actions()
//   assert_false(root.needs_frame())
//   shown.set(true)
//   assert_true(root.key_down(test_key_event(KeyTab)))
//   assert_eq(root.next_action_delay(), Some(500))
//   root.dispose()
//   value.set("released")
//   now.val = 10000.0
//   root.drain_actions()
//   assert_eq(root.next_action_delay(), None)
// }

///|
// test "activity postpones blinking without repeated scheduler notifications" {
//   let now = Ref(0.0)
//   let root = @fixture.mount(
//     () => @legacy.text_input(value=@reactive.signal("abc")),
//     text_layout_system=test_text_layout_system(),
//     clock=() => now.val,
//   )
//   defer root.dispose()
//   let size = @foundation.Size(width=200.0, height=40.0)
//   assert_true(root.key_down(test_key_event(KeyTab)))
//   let visible = root.record_scene(size~)
//   let wakeups = Ref(0)
//   root.set_wakeup(fn() { wakeups.val += 1 })
//   wakeups.val = 0
//   for time in [100.0, 200.0, 300.0, 400.0] {
//     now.val = time
//     assert_true(root.key_down(test_key_event(KeyEnd)))
//   }
//   assert_eq(wakeups.val, 0)
//   now.val = 500.0
//   root.drain_actions()
//   assert_false(root.needs_frame())
//   assert_eq(root.next_action_delay(), Some(400))
//   now.val = 900.0
//   root.drain_actions()
//   assert_eq(root.record_scene(size~).damage(visible).unwrap().size.width, 1.0)
//   assert_eq(wakeups.val, 2) // Early timer reschedule, then the actual blink.
// }

///|
// test "a blink observer can edit and blur without leaving duplicate timers" {
//   let now = Ref(0.0)
//   let root = @fixture.mount(
//     () => @legacy.text_input(value=@reactive.signal("abc")),
//     text_layout_system=test_text_layout_system(),
//     clock=() => now.val,
//   )
//   defer root.dispose()
//   let size = @foundation.Size(width=200.0, height=40.0)
//   assert_true(root.key_down(test_key_event(KeyTab)))
//   ignore(root.record_scene(size~))
//   let react = Ref(true)
//   ignore(
//     root.observe_frames(event => {
//       if event is Invalidated(_) && react.val {
//         react.val = false
//         ignore(root.text_input("!"))
//       }
//     }),
//   )
//   now.val = 500.0
//   root.drain_actions()
//   let edited = root.record_scene(size~)
//   assert_eq(root.next_action_delay(), Some(500))
//   now.val = 1000.0
//   root.drain_actions()
//   assert_eq(root.record_scene(size~).damage(edited).unwrap().size.width, 1.0)
//   assert_eq(root.next_action_delay(), Some(500))
//   ignore(
//     root.observe_frames(event => {
//       if event is Invalidated(_) {
//         root.focus_lost()
//       }
//     }),
//   )
//   now.val = 1500.0
//   root.drain_actions()
//   ignore(root.record_scene(size~))
//   assert_eq(root.next_action_delay(), None)
// }
