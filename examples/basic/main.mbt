///|
fn main raise {
  @skerry.run(App(title="Skerry", width=800, height=480, content=app_view))
}

///|
fn app_view() -> @view.View {
  let app = @skerry.current_app()
  let count = @reactive.signal(0)
  let name = @reactive.signal("")
  let accepted = @reactive.signal(false)
  let large_text = @reactive.signal(false)
  let language = @reactive.signal(Some("MoonBit"))
  let input_appearance = @style.Appearance().radius(10.0)
  let font_theme = @reactive.bind(fn() {
    {
      ..@view.current_theme(),
      font: @foundation.FontSpec::default().size(
        if large_text.get() {
          22.0
        } else {
          16.0
        },
      ),
    }
  })
  @view.style_scope(
    light_theme=font_theme,
    dark_theme=font_theme,
    inherit_styles=false,
    fn() {
      @elements.column(
        style=@elements.FlexStyle()
          .spacing(12.0)
          .padding(@foundation.Insets::all(24.0)),
      ) <| [
        @elements.text(
          "Skerry",
          style=@elements.TextStyle()
            .align_self(Center)
            .shrink(0.0)
            .font(@foundation.FontSpec::default().size(24.0)),
        ),
        @elements.row(
          style=@elements.FlexStyle()
            .spacing(12.0)
            .height(56.0)
            .shrink(0.0)
            .justify_content(SpaceBetween)
            .align_items(Center),
        ) <| [
          @controls.text_input(
            value=name,
            placeholder="Type here",
            style=@controls.TextInputStyle().surface(
              @style.BoxStyle()
              .appearance(input_appearance)
              .grow(1.0)
              .min_width(0.0)
              .max_width(600.0)
              .height(44.0)
              .hovered(
                @style.Appearance().stroke(
                  @foundation.Color::rgb(r=100, g=116, b=139),
                ),
              ),
            ),
          ),
          @controls.button(
            "Run",
            on_click=fn() { count.update(fn(n) { n + 1 }) },
            style=@controls.ButtonStyle().surface(
              @style.BoxStyle()
              .width(120.0)
              .height(44.0)
              .shrink(0.0)
              .background(@foundation.Color::rgb(r=56, g=92, b=219))
              .color(@foundation.Color::white())
              .stroke(@foundation.Color::rgb(r=31, g=64, b=164))
              .hovered(
                @style.Appearance().background(
                  @foundation.Color::rgb(r=49, g=86, b=205),
                ),
              )
              .pressed(
                @style.Appearance().background(
                  @foundation.Color::rgb(r=42, g=73, b=183),
                ),
              )
              .radius(10.0),
            ),
          ),
        ],
        @view.interactive(
          @elements.text(
            @reactive.bind(fn() {
              if large_text.get() {
                "Text size: 22px (activate for 16px). Tab changes focus."
              } else {
                "Text size: 16px (activate for 22px). Tab changes focus."
              }
            }),
            style=@elements.TextStyle()
              .shrink(0.0)
              .frame(
                @style.BoxStyle().focused(
                  @style.Appearance().outline(@style.accent_token),
                ),
              ),
          ),
          on_click=fn() { large_text.update(fn(value) { !value }) },
        ),
        @elements.row(
          style=@elements.FlexStyle()
            .spacing(16.0)
            .shrink(0.0)
            .align_items(Center),
        ) <| [
          @elements.text_of(
            count,
            style=@elements.TextStyle()
              .min_width(32.0)
              .font(@foundation.FontSpec::default().size(18.0)),
          ),
          @controls.checkbox(checked=accepted, label="Accept"),
          @controls.radio(label="Choice"),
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
          @controls.button(
            "Disabled",
            style=@controls.ButtonStyle().surface(
              @style.BoxStyle().width(104.0).height(32.0).shrink(0.0),
            ),
            disabled=true,
          ),
          @controls.menu(
            @controls.button(
              "Actions",
              style=@controls.ButtonStyle().surface(
                @style.BoxStyle().width(96.0).height(32.0),
              ),
            ),
            placement=BottomEnd,
            [
              @controls.MenuItem(
                "Reset counter",
                on_select=fn() { count.set(0) },
                disabled=@reactive.bind(fn() { count.get() == 0 }),
              ),
              @controls.MenuItem(
                "Clear name",
                on_select=fn() { name.set("") },
                disabled=@reactive.bind(fn() { name.get().is_empty() }),
              ),
              @controls.MenuItem::separator(),
              @controls.MenuItem::submenu("Appearance", [
                @controls.MenuItem("Light", on_select=fn() {
                  app.set_theme_mode(Light)
                }),
                @controls.MenuItem("Dark", on_select=fn() {
                  app.set_theme_mode(Dark)
                }),
                @controls.MenuItem("System", on_select=fn() {
                  app.set_theme_mode(System)
                }),
              ]),
            ],
          ),
        ],
        @elements.row(
          style=@elements.FlexStyle()
            .spacing(12.0)
            .shrink(0.0)
            .align_items(Center),
        ) <| [
          @controls.select(
            [
              @controls.SelectOption("MoonBit", label="MoonBit"),
              @controls.SelectOption("Rust", label="Rust"),
              @controls.SelectOption("Go", label="Go"),
              @controls.SelectOption("TypeScript", label="TypeScript"),
              @controls.SelectOption("Python", label="Python"),
              @controls.SelectOption("Swift", label="Swift"),
              @controls.SelectOption("Kotlin", label="Kotlin"),
              @controls.SelectOption("C++", label="C++"),
            ],
            selected=language,
            style=@controls.SelectStyle()
              .surface(@style.BoxStyle().width(240.0).shrink(0.0))
              .list(
                @style.BoxStyle()
                .max_height(180.0)
                .background(@style.control_surface_token)
                .stroke(@style.border_token)
                .radius(6.0),
              ),
          ),
          @controls.dialog(@controls.button("Edit name")) <| fn(close) {
            let draft = @reactive.signal(name.peek())
            @elements.column(style=@elements.FlexStyle().spacing(16.0)) <| [
              @elements.text(
                "Edit name",
                style=@elements.TextStyle().font(
                  @foundation.FontSpec::default().size(22.0),
                ),
              ),
              @elements.text("Changes apply when you save."),
              @controls.text_input(value=draft, placeholder="Your name"),
              @elements.row(
                style=@elements.FlexStyle().spacing(8.0).justify_content(End),
              ) <| [
                @controls.button("Cancel", on_click=close),
                @controls.button("Save", on_click=fn() {
                  name.set(draft.get())
                  close()
                }),
              ],
            ]
          },
        ],
        @elements.scroll_view(
          @elements.column(style=@elements.FlexStyle().spacing(8.0)) <| Array::makei(
            20,
            index => {
              @elements.text(
                "Scrollable row \{index + 1}",
                style=@elements.TextStyle().shrink(0.0),
              )
            },
          ),
          style=@style.BoxStyle()
            .grow(1.0)
            .min_height(0.0)
            .padding(@foundation.Insets::all(12.0))
            .stroke(@foundation.Color::rgb(r=203, g=213, b=225))
            .radius(10.0),
        ),
      ]
    },
  )
}
