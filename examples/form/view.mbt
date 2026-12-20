///|
fn form_view(model : FormModel) -> @view.View {
  let app = @skerry.current_app()
  let field_style = @style.BoxStyle().height(44.0).min_width(0.0).shrink(0.0)
  @elements.scroll_view(
    @elements.column()
    .style(
      @elements.FlexStyle().spacing(14.0).padding(@foundation.Insets::all(24.0)),
    )
    .children() <| [
      @elements.text("Contact form").style(
        @elements.TextStyle()
        .font(@foundation.FontSpec::default().size(26.0))
        .shrink(0.0),
      ),
      @elements.text(
        "Fill in both fields and accept to enable Save. Enter also submits.",
      ).style(@elements.TextStyle().shrink(0.0)),
      @elements.text("Name").style(@elements.TextStyle().shrink(0.0)),
      @legacy.text_input(
        value=model.name,
        placeholder="Your name",
        style=@legacy.TextInputStyle().surface(field_style),
        on_change=fn(_) { model.changed() },
        on_blur=fn() { model.name_touched.set(true) },
        on_submit=fn(_) { model.submit() },
      ).debug(name="name"),
      validation_message(fn() {
        if model.name_touched.get() || model.attempted.get() {
          model.name_error()
        } else {
          None
        }
      }),
      @elements.text("Email").style(@elements.TextStyle().shrink(0.0)),
      @legacy.text_input(
        value=model.email,
        placeholder="name@example.com",
        style=@legacy.TextInputStyle().surface(field_style),
        on_change=fn(_) { model.changed() },
        on_blur=fn() { model.email_touched.set(true) },
        on_submit=fn(_) { model.submit() },
      ).debug(name="email"),
      validation_message(fn() {
        if model.email_touched.get() || model.attempted.get() {
          model.email_error()
        } else {
          None
        }
      }),
      @elements.text("Email format").style(@elements.TextStyle().shrink(0.0)),
      @legacy.radio_group(
        model.format,
        [PlainText, Html],
        label=fn(format) { format.label() },
        style=@elements.FlexStyle().spacing(4.0).shrink(0.0),
        item_style=@legacy.RadioStyle().frame(
          @style.BoxStyle().height(28.0).min_width(0.0).shrink(0.0),
        ),
        on_change=fn(_) { model.changed() },
      ).debug(name="email-format"),
      @legacy.checkbox(
        checked=model.accepted,
        label="I agree to save these details",
        style=@legacy.CheckboxStyle().frame(@style.BoxStyle().shrink(0.0)),
        on_change=fn(_) { model.changed() },
      ),
      validation_message(fn() {
        if model.attempted.get() && !model.accepted.get() {
          Some("Accept before saving.")
        } else {
          None
        }
      }),
      @elements.row()
      .style(@elements.FlexStyle().spacing(12.0).shrink(0.0))
      .children() <| [
        @controls.button(
          @reactive.computed(fn() {
            if model.submitted.get() is Some(_) {
              "Saved"
            } else {
              "Save"
            }
          }),
        )
        .on_click(fn() { model.submit() })
        .style(
          @controls.ButtonStyle().surface(
            @style.BoxStyle().width(120.0).height(40.0),
          ),
        )
        .disabled(@reactive.computed(fn() { !model.valid() }))
        .build()
        .debug(name="save"),
        @view.interactive(
          on_click=fn() {
            app.set_theme_mode(
              match app.theme_mode() {
                System => Light
                Light => Dark
                Dark => System
              },
            )
          },
          @elements.text(
            @reactive.bind(fn() {
              match app.theme_mode() {
                System => "Theme: System"
                Light => "Theme: Light"
                Dark => "Theme: Dark"
              }
            }),
          ),
        ),
      ],
      @elements.text(
        @reactive.bind(fn() { model.submitted.get().unwrap_or("") }),
      )
      .style(@elements.TextStyle().shrink(0.0))
      .build()
      .debug(name="result"),
    ],
  )
  .build()
  .component("ContactForm")
}

///|
fn validation_message(message : () -> String?) -> @view.View {
  @elements.text(@reactive.bind(fn() { message().unwrap_or("") }))
  .style(@elements.TextStyle().shrink(0.0))
  .build()
  .component("ValidationMessage")
}
