///|
fn main raise {
  @skerry.run(App(title="Skerry", width=800, height=480, content=app_view))
}

///|
fn app_view() -> @view.Fragment {
  let app = @skerry.current_app()
  let count = @reactive.signal(0)
  //   let name = @reactive.signal("")
  let accepted = @reactive.signal(false)
  let choice = @reactive.signal(false)
  let large_text = @reactive.signal(false)
  //   let language = @reactive.signal(Some("MoonBit"))
  //   let input_appearance = @style.Appearance().radius(10.0)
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
      @elements.column()
      .style(
        @elements.FlexStyle()
        .spacing(12.0)
        .padding(@foundation.Insets::all(24.0)),
      )
      .children() <| [
        @elements.text("Skerry").style(
          @elements.TextStyle()
          .align_self(Center)
          .shrink(0.0)
          .font(@foundation.FontSpec::default().size(24.0)),
        ),
        @elements.row()
        .style(
          @elements.FlexStyle()
          .spacing(12.0)
          .height(56.0)
          .shrink(0.0)
          .justify_content(SpaceBetween)
          .align_items(Center),
        )
        .children() <| [
          //           @legacy.Control::text_input(
          //             value=name,
          //             placeholder="Type here",
          //             style=@legacy.TextInputStyle().surface(
          //               @style.BoxStyle()
          //               .appearance(input_appearance)
          //               .grow(1.0)
          //               .min_width(0.0)
          //               .max_width(600.0)
          //               .height(44.0)
          //               .hovered(
          //                 @style.Appearance().stroke(
          //                   @foundation.Color::rgb(r=100, g=116, b=139),
          //                 ),
          //               ),
          //             ),
          //           ),
          @controls.button("Run")
          .on_click(fn() { count.update(fn(n) { n + 1 }) })
          .style(
            @style.FlexStyle()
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
        ],
        text_size_switch(large_text),
        @elements.row()
        .style(
          @elements.FlexStyle().spacing(16.0).shrink(0.0).align_items(Center),
        )
        .children() <| [
          @elements.text_of(count).style(
            @elements.TextStyle()
            .min_width(32.0)
            .font(@foundation.FontSpec::default().size(18.0)),
          ),
          @controls.checkbox().checked(accepted).label("Accept"),
          @headless.Radio::root()
          .selected(choice)
          .style(@elements.FlexStyle().spacing(6.0))
          .children([
            @headless.Radio::indicator()
            .style(
              @elements.FlexStyle()
              .width(18.0)
              .height(18.0)
              .radius(9.0)
              .stroke(@style.border_token),
            )
            .child(
              @elements.box().style(
                @style.BoxStyle()
                .width(10.0)
                .height(10.0)
                .radius(5.0)
                .background(@style.accent_token),
              ),
            ),
            @elements.text("Choice"),
          ]),
          @headless.Button::root()
          .style(@elements.FlexStyle().height(32.0).radius(6.0))
          .on_click(fn() {
            app.set_theme_mode(
              match app.theme_mode() {
                System => Light
                Light => Dark
                Dark => System
              },
            )
          })
          .child(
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
          @controls.button("Disabled")
          .style(@style.FlexStyle().width(104.0).height(32.0).shrink(0.0))
          .disabled(true),
          //           @legacy.Control::menu(
          //             @controls.button("Actions").style(
          //               @style.FlexStyle().width(96.0).height(32.0),
          //             ),
          //             placement=BottomEnd,
          //             [
          //               @legacy.MenuItem(
          //                 "Reset counter",
          //                 on_select=fn() { count.set(0) },
          //                 disabled=@reactive.bind(fn() { count.get() == 0 }),
          //               ),
          //               @legacy.MenuItem(
          //                 "Clear name",
          //                 on_select=fn() { name.set("") },
          //                 disabled=@reactive.bind(fn() { name.get().is_empty() }),
          //               ),
          //               @legacy.MenuItem::separator(),
          //               @legacy.MenuItem::submenu("Appearance", [
          //                 @legacy.MenuItem("Light", on_select=fn() {
          //                   app.set_theme_mode(Light)
          //                 }),
          //                 @legacy.MenuItem("Dark", on_select=fn() {
          //                   app.set_theme_mode(Dark)
          //                 }),
          //                 @legacy.MenuItem("System", on_select=fn() {
          //                   app.set_theme_mode(System)
          //                 }),
          //               ]),
          //             ],
          //           ),
        ],
        //         @elements.row()
        //         .style(
        //           @elements.FlexStyle().spacing(12.0).shrink(0.0).align_items(Center),
        //         )
        //         .children() <| [
        //           @legacy.Control::select(
        //             [
        //               @legacy.SelectOption("MoonBit", label="MoonBit"),
        //               @legacy.SelectOption("Rust", label="Rust"),
        //               @legacy.SelectOption("Go", label="Go"),
        //               @legacy.SelectOption("TypeScript", label="TypeScript"),
        //               @legacy.SelectOption("Python", label="Python"),
        //               @legacy.SelectOption("Swift", label="Swift"),
        //               @legacy.SelectOption("Kotlin", label="Kotlin"),
        //               @legacy.SelectOption("C++", label="C++"),
        //             ],
        //             selected=language,
        //             style=@legacy.SelectStyle()
        //               .surface(@style.BoxStyle().width(240.0).shrink(0.0))
        //               .list(
        //                 @style.BoxStyle()
        //                 .max_height(180.0)
        //                 .background(@style.control_surface_token)
        //                 .stroke(@style.border_token)
        //                 .radius(6.0),
        //               ),
        //           ),
        //           @legacy.Control::dialog(@controls.button("Edit name")) <| fn(close) {
        //             let draft = @reactive.signal(name.peek())
        //             @elements.column()
        //             .style(@elements.FlexStyle().spacing(16.0))
        //             .children() <| [
        //               @elements.text("Edit name").style(
        //                 @elements.TextStyle().font(
        //                   @foundation.FontSpec::default().size(22.0),
        //                 ),
        //               ),
        //               @elements.text("Changes apply when you save."),
        //               @legacy.Control::text_input(value=draft, placeholder="Your name"),
        //               @elements.row()
        //               .style(@elements.FlexStyle().spacing(8.0).justify_content(End))
        //               .children() <| [
        //                 @controls.button("Cancel").on_click(close),
        //                 @controls.button("Save").on_click(fn() {
        //                   name.set(draft.get())
        //                   close()
        //                 }),
        //               ],
        //             ]
        //           },
        //         ],
        @elements.scroll_view(
          @elements.column()
          .style(@elements.FlexStyle().spacing(8.0))
          .children() <| Array::makei(20, index => {
            @elements.text("Scrollable row \{index + 1}").style(
              @elements.TextStyle().shrink(0.0),
            )
          }),
        ).style(
          @style.BoxStyle()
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
