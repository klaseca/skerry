///|
// Concrete style defaults for built-in controls and the local Card component.
fn light_theme() -> @style.Theme {
  rounded_theme(Palette(accent=@foundation.Color::rgb(r=91, g=66, b=190)))
}

///|
fn dark_theme() -> @style.Theme {
  rounded_theme({
    ..@style.Palette::dark(),
    accent: @foundation.Color::rgb(r=199, g=179, b=255),
  })
}

///|
fn rounded_theme(palette : @style.Palette) -> @style.Theme {
  Theme(
    palette~,
    styles=@style.Styles()
      .set(
        @controls.button_token,
        @style.FlexStyle()
        .height(44.0)
        .padding(@foundation.Insets::symmetric(horizontal=20.0, vertical=10.0))
        .radius(22.0)
        .shrink(0.0),
      )
      //       .add(
      //         @legacy.TextInputStyle().surface(
      //           @style.BoxStyle()
      //           .height(44.0)
      //           .padding(
      //             @foundation.Insets::symmetric(horizontal=16.0, vertical=10.0),
      //           )
      //           .radius(12.0)
      //           .shrink(0.0),
      //         ),
      //       )
      .add(
        CardStyle()
        .surface(
          @elements.FlexStyle()
          .padding(@foundation.Insets::all(16.0))
          .spacing(12.0)
          .radius(12.0)
          .background(@style.surface_token)
          .stroke(@style.accent_token),
        )
        .title(
          @elements.TextStyle()
          .font(@foundation.FontSpec::default().size(20.0))
          .color(@style.accent_token),
        ),
      ),
  )
}

///|
fn preview_light() -> @style.Theme {
  rounded_theme(Palette(accent=@foundation.Color::rgb(r=25, g=120, b=85)))
}

///|
fn preview_dark() -> @style.Theme {
  rounded_theme({
    ..@style.Palette::dark(),
    accent: @foundation.Color::rgb(r=130, g=220, b=175),
  })
}
