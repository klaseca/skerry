///|
struct DamageSurface {
  mut pixels : Bytes
  width : Int32
  height : Int32
  locks : Array[@render.PixelRect]
  mut fail_next : Bool
}

///|
fn DamageSurface::DamageSurface(width : Int32, height : Int32) -> DamageSurface {
  {
    pixels: Bytes::make(width * height * 4, b'\xe7'),
    width,
    height,
    locks: [],
    fail_next: false,
  }
}

///|
struct DamageFactory {
  surface : DamageSurface
}

///|
impl @render.SurfaceFactory for DamageFactory with fn raster(self) {
  self.surface
}

///|
impl @render.Surface for DamageSurface with fn output_size(self) {
  { width: self.width, height: self.height, }
}

///|
impl @render.Surface for DamageSurface with fn resize(_, _, _, _) {
  false
}

///|
impl @render.Surface for DamageSurface with fn present(_, _, _) {
  ()
}

///|
impl @render.Surface for DamageSurface with fn restore(_, _, _) {
  true
}

///|
fn damage_test_memory(bytes : Bytes) -> @render.RasterMemory = "%identity"

///|
impl @render.RasterSurface for DamageSurface with fn with_pixels(
  self,
  region,
  scale,
  draw,
) {
  self.locks.push(region)
  // Model SDL's write-only lock: no previous pixels in the requested region.
  let scratch = Bytes::make(region.width * region.height * 4, b'\xe7')
  draw(
    @render.RasterTarget(
      memory=damage_test_memory(scratch),
      width=region.width,
      height=region.height,
      row_bytes=region.width * 4,
      format=Bgra8888Premultiplied,
      scale~,
      x=region.x,
      y=region.y,
      viewport={ width: self.width, height: self.height, },
    ),
  )
  let old = self.pixels
  self.pixels = Bytes::makei(old.length(), fn(index) {
    let x = index / 4 % self.width
    let y = index / 4 / self.width
    if x >= region.x &&
      x < region.x + region.width &&
      y >= region.y &&
      y < region.y + region.height {
      scratch[((y - region.y) * region.width + x - region.x) * 4 + index % 4]
    } else {
      old[index]
    }
  })
  if self.fail_next {
    self.fail_next = false
    self.pixels = Bytes::make(old.length(), b'\xe7')
    raise DamageWriteFailed
  }
}

///|
suberror DamageWriteFailed {
  DamageWriteFailed
}

///|
test "partial raster frames equal full redraw with discarded lock memory at fractional scale" {
  let text_system = @skia_text.text_layout_system()
  defer text_system.dispose()
  for scale in [0.5, 1.0, 1.25, 1.5, 1.75, 2.0] {
    let width = (160.0 * scale).to_int()
    let height = (100.0 * scale).to_int()
    let actual = DamageSurface(width, height)
    let expected = DamageSurface(width, height)
    let incremental = @skia.raster_renderer(DamageFactory::{ surface: actual, })
    defer incremental.dispose()
    let full = @skia.raster_renderer(DamageFactory::{ surface: expected, })
    defer full.dispose()
    let visible = @reactive.signal(true)
    let marker = @reactive.signal(20.25)
    let build = fn() {
      @view.element(
        style=@style.BoxStyle(),
        painter=@view.Painter(fn(context, frame) {
          context.renderer.fill_rect(frame, @foundation.Color::white())
          context.renderer.push_clip(
            @foundation.Rect(x=5.25, y=4.5, width=140.0, height=88.0),
          )
          context.draw_text(
            "Background",
            frame,
            context.font,
            @foundation.Color::black(),
            TextStart,
          )
          context.renderer.stroke_rounded_rect(
            @foundation.RoundedRect(
              rect=@foundation.Rect(x=10.25, y=15.5, width=100.0, height=60.0),
              radius=8.0,
            ),
            @foundation.Color::accent(),
            3.0,
          )
          if visible.get() {
            context.renderer.fill_rect(
              @foundation.Rect(x=marker.get(), y=25.0, width=1.0, height=20.0),
              @foundation.Color::black(),
            )
          }
          context.renderer.fill_rect(
            frame,
            @foundation.Color::rgba(r=60, g=80, b=110, a=90),
          )
          context.renderer.pop_clip()
        }),
        reactivity=@view.Reactivity::paint(fn() {
          ignore(visible.get())
          ignore(marker.get())
        }),
      )
    }
    let root = @fixture.mount(build, text_layout_system=text_system)
    defer root.dispose()
    let reference = @fixture.mount(build, text_layout_system=text_system)
    defer reference.dispose()
    for step in 0..<6 {
      match step {
        1 | 3 => visible.set(false)
        2 | 4 => {
          marker.set(41.75)
          visible.set(true)
        }
        5 => incremental.invalidate()
        _ => ()
      }
      incremental.render(
        root,
        width,
        height,
        scale,
        @foundation.Color::transparent(),
      )
      reference.mark_paint_dirty()
      full.invalidate()
      full.render(
        reference,
        width,
        height,
        scale,
        @foundation.Color::transparent(),
      )
      assert_eq(
        actual.pixels,
        expected.pixels,
        msg="frame \{step} at scale \{scale}",
      )
      let lock = actual.locks.last().unwrap()
      if step > 0 && step < 5 {
        assert_true(lock.width * lock.height < width * height / 10)
      } else {
        assert_eq((lock.width, lock.height), (width, height))
      }
    }
    let locks = actual.locks.length()
    incremental.render(
      root,
      width,
      height,
      scale,
      @foundation.Color::transparent(),
    )
    assert_eq(actual.locks.length(), locks)
  }
}

///|
// test "incremental scrolling keyed removal images and nested overlays equal full frame output" {
//   let text_system = @skia_text.text_layout_system()
//   defer text_system.dispose()
//   for scale in [0.5, 1.0, 1.25, 1.5, 1.75, 2.0] {
//     let width = (240.0 * scale).to_int()
//     let height = (180.0 * scale).to_int()
//     let actual = DamageSurface(width, height)
//     let expected = DamageSurface(width, height)
//     let renderer = @skia.raster_renderer(DamageFactory::{ surface: actual, })
//     defer renderer.dispose()
//     let full = @skia.raster_renderer(DamageFactory::{ surface: expected, })
//     defer full.dispose()
//     let popup = @reactive.signal(false)
//     let modal = @reactive.signal(false)
//     let offset = @reactive.signal(0.0)
//     let title = @reactive.signal("Option")
//     let items = @reactive.signal([1, 2, 3, 4, 5, 6])
//     let image = @foundation.Image(
//       width=2,
//       height=1,
//       b"\x00\x00\xff\xff\xff\x00\x00\x80",
//     )
//     let build = fn() {
//       @elements.column(
//         [
//           @elements.scroll_view(
//             @elements.column([
//               @elements.image(
//                 image,
//                 style=@elements.ImageStyle().width(90.0).height(24.0),
//               ),
//               @elements.for_each(() => items.get(), id => id, item => {
//                 @elements.text(
//                   @reactive.bind(() => "Row \{item()}"),
//                   style=@elements.TextStyle().frame(
//                     @style.BoxStyle().height(25.0),
//                   ),
//                 )
//               }).build(),
//             ]),
//             offset~,
//             style=@style.BoxStyle().height(65.0),
//           ),
//           @view.popup(
//             @controls.button("Popup").build(),
//             open=popup,
//             trigger=Manual,
//             fn(_) {
//               @elements.column(
//                 [
//                   @controls.button(title).build(),
//                   @elements.image(
//                     image,
//                     style=@elements.ImageStyle().width(40.0).height(20.0),
//                   ),
//                 ],
//                 style=@elements.FlexStyle().background(
//                   @foundation.Color::rgba(r=10, g=90, b=150, a=130),
//                 ),
//               )
//             },
//           ),
//           @legacy.dialog(
//             @controls.button("Dialog").build(),
//             open=modal,
//             trigger=Manual,
//             style=@legacy.DialogStyle().surface(
//               @style.BoxStyle()
//               .width(150.0)
//               .padding(@foundation.Insets::all(8.0)),
//             ),
//             fn(_) {
//               @elements.column([
//                 @elements.text(title),
//                 @view.popup(
//                   @controls.button("Nested").build(),
//                   open=@reactive.signal(true),
//                   trigger=Manual,
//                   fn(_) { @elements.text("Floating content") },
//                 ),
//               ])
//             },
//           ),
//         ],
//         style=@elements.FlexStyle()
//           .padding(@foundation.Insets::all(7.25))
//           .spacing(5.5),
//       )
//     }
//     let root = @fixture.mount(build, text_layout_system=text_system)
//     defer root.dispose()
//     let reference = @fixture.mount(build, text_layout_system=text_system)
//     defer reference.dispose()
//     for step in 0..<10 {
//       match step {
//         1 => offset.set(25.5)
//         2 => popup.set(true)
//         3 => title.set("Changed option")
//         4 => items.set([6, 3, 1])
//         5 => modal.set(true)
//         6 => popup.set(false)
//         7 => modal.set(false)
//         8 => {
//           offset.set(0.0)
//           items.set([])
//         }
//         9 => {
//           items.set([4, 2])
//           title.set("Again")
//         }
//         _ => ()
//       }
//       renderer.render(root, width, height, scale, @foundation.Color::white())
//       reference.mark_paint_dirty()
//       full.invalidate()
//       full.render(reference, width, height, scale, @foundation.Color::white())
//       assert_eq(
//         actual.pixels,
//         expected.pixels,
//         msg="overlay/scroll frame \{step} at \{scale}",
//       )
//     }
//   }
// }

///|
test "failed partial writes discard preserved contents and fully reconstruct the next frame" {
  let text_system = @skia_text.text_layout_system()
  defer text_system.dispose()
  let actual = DamageSurface(120, 80)
  let expected = DamageSurface(120, 80)
  let renderer = @skia.raster_renderer(DamageFactory::{ surface: actual, })
  defer renderer.dispose()
  let full = @skia.raster_renderer(DamageFactory::{ surface: expected, })
  defer full.dispose()
  let visible = @reactive.signal(true)
  let build = fn() {
    @view.element(
      style=@style.BoxStyle(),
      painter=@view.Painter(fn(context, frame) {
        context.renderer.fill_rect(frame, @foundation.Color::white())
        if visible.get() {
          context.renderer.fill_rect(
            @foundation.Rect(x=20.0, y=20.0, width=1.0, height=20.0),
            @foundation.Color::black(),
          )
        }
      }),
    )
  }
  let root = @fixture.mount(build, text_layout_system=text_system)
  defer root.dispose()
  let reference = @fixture.mount(build, text_layout_system=text_system)
  defer reference.dispose()
  renderer.render(root, 120, 80, 1.0, @foundation.Color::transparent())
  visible.set(false)
  actual.fail_next = true
  let failed = try {
    renderer.render(root, 120, 80, 1.0, @foundation.Color::transparent())
    false
  } catch {
    DamageWriteFailed => true
    error => raise error
  }
  assert_true(failed)
  renderer.render(root, 120, 80, 1.0, @foundation.Color::transparent())
  full.render(reference, 120, 80, 1.0, @foundation.Color::transparent())
  assert_eq(actual.pixels, expected.pixels)
  assert_eq(
    actual.locks.last(),
    Some(@render.PixelRect::{ x: 0, y: 0, width: 120, height: 80, }),
  )
}

///|
// test "real input caret blinking updates only its pixels and equals a complete raster frame" {
//   let text_system = @skia_text.text_layout_system()
//   defer text_system.dispose()
//   for scale in [1.0, 1.25, 1.5, 1.75, 2.0] {
//     let width = (240.0 * scale).to_int()
//     let height = (100.0 * scale).to_int()
//     let actual = DamageSurface(width, height)
//     let expected = DamageSurface(width, height)
//     let renderer = @skia.raster_renderer(DamageFactory::{ surface: actual, })
//     defer renderer.dispose()
//     let full = @skia.raster_renderer(DamageFactory::{ surface: expected, })
//     defer full.dispose()
//     let now = Ref(0.0)
//     let backgrounds = Ref(0)
//     let build = fn(calls : Ref[Int32]) {
//       @elements.column([
//         @view.element(
//           style=@style.BoxStyle().height(24.0),
//           painter=@view.Painter(fn(context, frame) {
//             calls.val += 1
//             context.draw_text_block(
//               "Stable background",
//               frame,
//               context.font,
//               @foundation.Color::black(),
//               TextStart,
//             )
//           }),
//         ),
//         @legacy.text_input(value=@reactive.signal("Blink")),
//       ])
//     }
//     let root = @fixture.mount(
//       () => build(backgrounds),
//       text_layout_system=text_system,
//       clock=() => now.val,
//     )
//     defer root.dispose()
//     let reference = @fixture.mount(
//       () => build(Ref(0)),
//       text_layout_system=text_system,
//       clock=() => now.val,
//     )
//     defer reference.dispose()
//     assert_true(root.key_down(@foundation.KeyEvent(key=KeyTab)))
//     assert_true(reference.key_down(@foundation.KeyEvent(key=KeyTab)))
//     let mut layouts = 0
//     let mut measures = 0
//     for time in [0.0, 500.0, 1000.0, 1500.0] {
//       now.val = time
//       root.drain_actions()
//       reference.drain_actions()
//       renderer.render(root, width, height, scale, @foundation.Color::white())
//       reference.mark_paint_dirty()
//       full.invalidate()
//       full.render(reference, width, height, scale, @foundation.Color::white())
//       assert_eq(
//         actual.pixels,
//         expected.pixels,
//         msg="blink at \{time}, scale \{scale}",
//       )
//       if time == 0.0 {
//         layouts = root.frame_stats().layout_count
//         measures = root.frame_stats().text_measure_count
//       } else {
//         assert_eq(backgrounds.val, 1)
//         let lock = actual.locks.last().unwrap()
//         assert_true(lock.width <= (scale + 3.0).ceil().to_int())
//         assert_true(lock.width * lock.height < width * height / 50)
//         assert_eq(root.frame_stats().layout_count, layouts)
//         assert_eq(root.frame_stats().text_measure_count, measures)
//       }
//     }
//     root.focus_lost()
//     renderer.render(root, width, height, scale, @foundation.Color::white())
//     assert_eq(root.next_action_delay(), None)
//   }
// }

///|
test "moving hover between buttons redraws their bounds instead of unchanged text clips" {
  let text_system = @skia_text.text_layout_system()
  defer text_system.dispose()
  for scale in [1.0, 1.25, 1.5, 1.75, 2.0] {
    let width = (240.0 * scale).to_int()
    let height = (180.0 * scale).to_int()
    let actual = DamageSurface(width, height)
    let expected = DamageSurface(width, height)
    let renderer = @skia.raster_renderer(DamageFactory::{ surface: actual, })
    defer renderer.dispose()
    let full = @skia.raster_renderer(DamageFactory::{ surface: expected, })
    defer full.dispose()
    let build = () => {
      @fixture.column([
        @controls.button("First").style(@style.FlexStyle().height(40.0)).build(),
        @controls.button("Second")
        .style(@style.FlexStyle().height(40.0))
        .build(),
        @fixture.text("The rest of the window stays unchanged"),
      ])
    }
    let root = @fixture.mount(build, text_layout_system=text_system)
    defer root.dispose()
    let reference = @fixture.mount(build, text_layout_system=text_system)
    defer reference.dispose()
    let size = @foundation.Size(width=240.0, height=180.0)
    let mut layouts = 0
    let mut measures = 0
    for index, y in [20.0, 60.0, 20.0] {
      let point = @foundation.Point(x=20.0, y~)
      ignore(root.pointer_move(size~, point~))
      ignore(reference.pointer_move(size~, point~))
      renderer.render(root, width, height, scale, @foundation.Color::white())
      reference.mark_paint_dirty()
      full.invalidate()
      full.render(reference, width, height, scale, @foundation.Color::white())
      assert_eq(
        actual.pixels,
        expected.pixels,
        msg="hover at \{y}, scale \{scale}",
      )
      if index == 0 {
        layouts = root.frame_stats().layout_count
        measures = root.frame_stats().text_measure_count
      } else {
        let lock = actual.locks.last().unwrap()
        assert_true(lock.height <= (80.0 * scale + 2.0).ceil().to_int())
        assert_true(lock.width * lock.height < width * height / 2)
        assert_eq(root.frame_stats().layout_count, layouts)
        assert_eq(root.frame_stats().text_measure_count, measures)
      }
    }
  }
}
