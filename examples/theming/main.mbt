///|
fn main raise {
  @skerry.run(
    App(
      title="Skerry: reusable theme",
      width=620,
      height=600,
      light_theme=light_theme(),
      dark_theme=dark_theme(),
      content=app_view,
    ),
  )
}

///|
fn app_view() -> @elements.Flex {
  let app = @skerry.current_app()
  let name = @reactive.signal("Alex")
  let saved = @reactive.signal("")
  let shared = @style.BoxStyle()
    .background(@style.accent_token)
    .color(@style.on_accent_token)
    .grow(1.0)
  @elements.column()
  .style(
    @elements.FlexStyle().spacing(14.0).padding(@foundation.Insets::all(24.0)),
  )
  .children() <| [
    @elements.text("Reusable theme").style(
      @elements.TextStyle().font(@foundation.FontSpec::default().size(24.0)),
    ),
    @elements.text("Keep typing or selecting text while changing the theme."),
    @elements.row().style(@elements.FlexStyle().spacing(12.0)).children() <| [
      @controls.button("Shared BoxStyle").style(
        @style.FlexStyle().surface(shared),
      ),
      @view.style_scope(light_theme=preview_light(), dark_theme=preview_dark()) <| fn() {
        @controls.button("Same BoxStyle, local theme").style(
          @style.FlexStyle().surface(shared),
        )
      },
    ],
    @view.style_scope(
      styles=@style.Styles().set(
        @controls.button_token,
        @style.FlexStyle().radius(12.0),
      ),
    ) <| fn() {
      card("Account", [
        // Restore the editable name when TextInput returns.
        // @legacy.Control::text_input(value=name, placeholder="Your name"),
        @elements.text(name),
        @controls.button("Save (scoped)").on_click(fn() {
          saved.set(name.get())
        }),
        @controls.button("Clear (fixed color)")
        .style(
          @style.FlexStyle()
          .radius(0.0)
          .background(@foundation.Color::rgb(r=150, g=50, b=60))
          .color(@foundation.Color::white()),
        )
        .on_click(fn() { saved.set("") }),
      ])
    },
    @controls.button(
      @reactive.bind(fn() {
        match app.theme_mode() {
          System => "Theme: System"
          Light => "Theme: Light"
          Dark => "Theme: Dark"
        }
      }),
    ).on_click(fn() {
      app.set_theme_mode(
        match app.theme_mode() {
          System => Light
          Light => Dark
          Dark => System
        },
      )
    }),
    @controls.button("Disabled").disabled(true),
    @elements.text(@reactive.bind(() => "Saved: \{saved.get()}")),
  ]
}
