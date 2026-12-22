///|
fn main raise {
  // Run from the repository root. Load resources once, before creating the UI.
  let landscape = @skia_render.load_image(
    "examples/images/assets/landscape.jpg",
  )
  let tiles = @skia_render.load_image("examples/images/assets/tiles.png")
  @skerry.run(
    @skerry.App(title="Skerry Images", width=640, height=620, content=fn() {
      image_demo(landscape, tiles)
    }),
  )
}

///|
fn image_demo(
  landscape : @foundation.Image,
  tiles : @foundation.Image,
) -> @elements.ScrollView {
  let selected = @reactive.signal(landscape)
  let fit = @reactive.signal(@foundation.ImageFit::Contain)
  let alignment = @reactive.signal(@foundation.ImageAlignment::Center)
  let visible = @reactive.signal(true)
  let style = @elements.ImageStyle::computed(fn() {
    @elements.ImageStyle()
    .height(280.0)
    .fit(fit.get())
    .align(alignment.get())
    .frame(@style.BoxStyle().background(@style.control_surface_token))
  })
  @elements.scroll_view(
    @elements.column()
    .style(
      @elements.FlexStyle().spacing(16.0).padding(@foundation.Insets::all(24.0)),
    )
    .children() <| [
      @elements.text("Images: PNG transparency and JPEG"),
      @elements.text("Change fit, crop alignment, source or visibility."),
      @elements.row().style(@elements.FlexStyle().spacing(8.0)).children() <| [
        @controls.button("Contain").on_click(fn() { fit.set(Contain) }),
        @controls.button("Cover").on_click(fn() { fit.set(Cover) }),
        @controls.button("Fill").on_click(fn() { fit.set(Fill) }),
      ],
      @elements.row().style(@elements.FlexStyle().spacing(8.0)).children() <| [
        @controls.button("JPEG").on_click(fn() { selected.set(landscape) }),
        @controls.button("PNG").on_click(fn() { selected.set(tiles) }),
        @controls.button("Align").on_click(fn() {
          alignment.set(
            match alignment.get() {
              TopLeft => Center
              Center => BottomRight
              _ => TopLeft
            },
          )
        }),
      ],
      @controls.checkbox().checked(visible).label("Show image"),
      @view.show(fn() { visible.get() }, fn() {
        @elements.image(selected).style(style)
      }),
      @elements.text(
        "One fixed width, with height from the image's aspect ratio:",
      ),
      @elements.image(landscape).style(@elements.ImageStyle().width(240.0)),
    ],
  )
}
