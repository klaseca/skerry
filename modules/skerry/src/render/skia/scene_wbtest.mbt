///|
test "fade overlapping primitives independently, nest opacity, and restore the clip on both targets" {
  let painter = Renderer()
  defer painter.dispose()
  let draw = fn(renderer : &@foundation.SceneRenderer) {
    let black = @foundation.Color::black()
    let white = @foundation.Color::white()
    renderer.clear(white)
    renderer.with_opacity(0.0, fn() { renderer.clear(black) })
    renderer.with_opacity(0.5, fn() {
      renderer.clear(black)
      renderer.fill_rect(Rect(x=0.0, y=0.0, width=2.0, height=1.0), black)
      renderer.fill_rect(Rect(x=1.0, y=0.0, width=1.0, height=1.0), black)
      renderer.push_clip(Rect(x=2.0, y=0.0, width=1.0, height=1.0))
      renderer.with_opacity(0.5, fn() {
        renderer.fill_rect(Rect(x=0.0, y=0.0, width=4.0, height=1.0), black)
      })
      renderer.pop_clip()
    })
    renderer.fill_rect(Rect(x=4.0, y=0.0, width=1.0, height=1.0), black)
  }
  let recorder = @foundation.SceneRecorder(Size(width=5.0, height=1.0))
  draw(recorder)
  let scene = recorder.finish()
  for replay in [false, true] {
    let paint = fn(renderer : &@foundation.SceneRenderer) {
      if replay {
        scene.replay(renderer)
      } else {
        draw(renderer)
      }
    }
    let pixels = Bytes::make(20, b'\x00')
    let target = @render.RasterTarget(
      memory=raster_test_memory(pixels),
      width=5,
      height=1,
      row_bytes=20,
      format=Bgra8888Premultiplied,
      scale=1.0,
    )
    painter.render_to_raster(target, r => paint(r))
    let surface = @skia_lib.Surface(width=5, height=1)
    defer surface.dispose()
    painter.draw(surface.canvas(), r => paint(r))
    for data in [pixels, surface.read_pixels().data] {
      assert_true(data[4].to_int() >= 62 && data[4].to_int() <= 65)
      assert_true(data[0].to_int() >= 126 && data[0].to_int() <= 128)
      assert_true(data[8].to_int() >= 190 && data[8].to_int() <= 192)
      assert_eq(data[12], b'\xff')
      assert_eq(data[16], b'\x00')
    }
  }
}

///|
test "text opacity multiplies glyph coverage and source alpha" {
  let painter = Renderer()
  defer painter.dispose()
  let surface = @skia_lib.Surface(width=96, height=40)
  defer surface.dispose()
  let run : @foundation.TextRun = {
    text: "Hello",
    frame: Rect(x=0.0, y=0.0, width=96.0, height=40.0),
    baseline: 30.0,
    font: @foundation.FontSpec::default().size(24.0),
    color: @foundation.Color::rgba(r=0, g=0, b=0, a=128),
  }
  fn render(opacity : Double) -> Bytes raise {
    painter.draw(surface.canvas(), fn(renderer) {
      renderer.clear(@foundation.Color::transparent())
      renderer.with_opacity(opacity, fn() { renderer.draw_text(run) })
    })
    surface.read_pixels().data
  }
  let original = render(1.0)
  let faded = render(0.5)
  let mut visible = false
  for i = 3; i < original.length(); i = i + 4 {
    let alpha = original[i].to_int()
    if alpha > 0 {
      visible = true
    }
    assert_true((faded[i].to_int() * 2 - alpha).abs() <= 2)
  }
  assert_true(visible)
}

///|
test "recorded scene replay equals immediate native paint including fractional clips and glyph overhang" {
  let text_system = @skia_text.text_layout_system()
  defer text_system.dispose()
  let renderer = Renderer()
  defer renderer.dispose()
  let root = @runtime.mount(
    fn() {
      @view.element(
        style=@style.BoxStyle(),
        painter=@view.Painter(fn(context, frame) {
          context.renderer.fill_rect(frame, @foundation.Color::white())
          context.renderer.push_clip(
            @foundation.Rect(x=6.25, y=5.5, width=90.0, height=60.0),
          )
          context.renderer.fill_rounded_rect(
            @foundation.RoundedRect(
              rect=@foundation.Rect(x=3.0, y=3.0, width=80.0, height=58.0),
              radius=13.5,
            ),
            @foundation.Color::rgba(r=20, g=80, b=180, a=160),
          )
          context.renderer.push_clip(
            @foundation.Rect(x=6.75, y=5.25, width=90.0, height=45.0),
          )
          context.draw_text(
            "jÁ Background",
            @foundation.Rect(x=10.0, y=7.0, width=1.0, height=20.0),
            context.font,
            @foundation.Color::black(),
            TextStart,
          )
          context.renderer.draw_line(
            @foundation.Point(x=8.2, y=50.4),
            @foundation.Point(x=80.4, y=9.2),
            @foundation.Color::accent(),
            1.5,
          )
          context.renderer.pop_clip()
          context.renderer.stroke_rect(
            @foundation.Rect(x=15.25, y=20.5, width=30.0, height=20.0),
            @foundation.Color::black(),
            0.0,
          )
          // Disjoint geometric bounds can still cover the same device pixel
          // when both the clip and the shape have antialiased edges.
          context.renderer.push_clip(
            @foundation.Rect(x=80.75, y=35.0, width=10.0, height=10.0),
          )
          context.renderer.fill_rounded_rect(
            @foundation.RoundedRect(
              rect=@foundation.Rect(x=75.0, y=35.0, width=5.25, height=10.0),
              radius=0.0,
            ),
            @foundation.Color::black(),
          )
          context.renderer.pop_clip()
          context.renderer.pop_clip()
        }),
      )
    },
    text_layout_system=text_system,
  )
  defer root.dispose()
  for scale in [0.5, 1.0, 1.25, 1.5, 1.75, 2.0] {
    let width = (110.0 * scale).to_int()
    let height = (80.0 * scale).to_int()
    let expected = Bytes::make(width * height * 4, b'\xe7')
    let actual = Bytes::make(width * height * 4, b'\xe7')
    let target = fn(bytes) raise {
      @render.RasterTarget(
        memory=raster_test_memory(bytes),
        width~,
        height~,
        row_bytes=width * 4,
        format=Bgra8888Premultiplied,
        scale~,
      )
    }
    renderer.render(root, target(expected), @foundation.Color::transparent())
    let scene = root.record_scene(size=target(actual).logical_size())
    renderer.render_to_raster(
      target(actual),
      scene_renderer => scene.replay(scene_renderer, fringe=1.0 / scale),
      scene~,
    )
    assert_eq(actual, expected, msg="recording at scale \{scale}")
  }
}

///|
test "preserved scene composition replaces discarded back buffers including transparent pixels" {
  let text_system = @skia_text.text_layout_system()
  defer text_system.dispose()
  let painter = Renderer()
  defer painter.dispose()
  let retained = RetainedFrame()
  defer retained.dispose()
  let visible = @reactive.signal(true)
  let root = @runtime.mount(
    fn() {
      @view.element(
        style=@style.BoxStyle().opacity(0.65),
        painter=@view.Painter(fn(context, _) {
          context.renderer.fill_rounded_rect(
            @foundation.RoundedRect(
              rect=@foundation.Rect(x=10.25, y=8.5, width=50.0, height=40.0),
              radius=9.0,
            ),
            @foundation.Color::rgba(r=30, g=60, b=120, a=90),
          )
          if visible.get() {
            context.renderer.fill_rect(
              @foundation.Rect(x=30.25, y=20.5, width=1.0, height=18.0),
              @foundation.Color::rgba(r=200, g=40, b=20, a=180),
            )
          }
        }),
      )
    },
    text_layout_system=text_system,
  )
  defer root.dispose()
  for scale in [0.5, 1.0, 1.25, 1.5, 1.75, 2.0] {
    for step in 0..<6 {
      visible.set(step % 2 == 0)
      let width = ((if step >= 4 { 120.0 } else { 80.0 }) * scale).to_int()
      let height = (60.0 * scale).to_int()
      // Fresh contents model an arbitrary native back buffer after swapping.
      let destination = @skia_lib.Surface(width~, height~)
      defer destination.dispose()
      destination.canvas().clear(@skia_lib.Color(a=255, r=80, g=90, b=100))
      retained.prepare(width, height, info => {
        destination.make_surface_with_info(info)
      })
      retained.render(
        painter,
        root,
        destination.canvas(),
        width,
        height,
        scale,
        @foundation.Color::transparent(),
      )
      // Keep the cache format the same in the full reference: Skia's RGBA/BGRA
      // raster pipelines can round translucent edges differently.
      let full = @skia_lib.Surface::raster(
        @skia_lib.ImageInfo(
          width~,
          height~,
          color_type=@skia_sys.RGBA_8888_SK_COLORTYPE,
        ),
      )
      defer full.dispose()
      let canvas = full.canvas()
      canvas.scale(Float::from_double(scale), Float::from_double(scale))
      painter.draw(canvas, renderer => {
        root.paint(
          renderer,
          size=@foundation.Size(
            width=width.to_double() / scale,
            height=height.to_double() / scale,
          ),
          clear=@foundation.Color::transparent(),
        )
      })
      let expected = @skia_lib.Surface(width~, height~)
      defer expected.dispose()
      expected.canvas().clear(@skia_lib.Color(a=0, r=0, g=0, b=0))
      painter.paint.set_style(Fill)
      painter.paint.set_color(@skia_lib.Color(a=255, r=255, g=255, b=255))
      full.draw(expected.canvas(), painter.paint)
      assert_eq(
        destination.read_pixels().data,
        expected.read_pixels().data,
        msg="frame \{step}, scale \{scale}",
      )
    }
  }
}
