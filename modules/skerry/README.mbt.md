# Skerry

`klaseca/skerry` is an experimental native desktop UI framework for MoonBit. The
default host uses SDL 3 for windows and input. Skia provides CPU rendering
(the default), OpenGL rendering and Windows D3D12 rendering.

Applications are composed declaratively from views. Reactive state updates their
properties and structure, while typed styles and scoped themes control appearance.

## Getting started

Clone the repository and use its workspace:

```sh
git clone https://github.com/klaseca/skerry.git
cd skerry
```

Only the native target is supported.

Use the MoonBit compiler version recorded in the root `.moonbit-version` file.
Install Node.js for the native build hooks and make a native C compiler available.
On Windows, the compiler must use an MSVC-compatible ABI.

From the repository root, prepare the native libraries once and run the
basic example.

```sh
moonx setup.mbtx
moon run examples/basic
```

The [repository README](https://github.com/klaseca/skerry#getting-started)
provides the environment setup and development commands.

## Native dependencies

The framework uses the published `klaseca/sdl` and `klaseca/skia` modules. Their
prebuild hooks resolve the native development libraries when a native package is
built or tested.

The setup script installs both libraries under `_build/.artifacts`. If you
already have compatible native libraries, you can skip setup and use the
manual configuration below.

Set `SDL3_INSTALL_PATH` when SDL is not discoverable through `pkg-config`,
vcpkg, `CMAKE_PREFIX_PATH`, or the compiler toolchain. The path must point to an
SDL development installation containing `include/SDL3/SDL.h` and its link
library.

Set `SKIA_PATH` to a Skia dependency root containing:

```text
<SKIA_PATH>/include/c/sk_types.h
<SKIA_PATH>/out/<system>/<architecture>/release/libSkiaSharp.*
```

The SDL and Skia repositories contain the complete native setup and build
instructions:

- <https://github.com/klaseca/sdl-mbt>
- <https://github.com/klaseca/skia-mbt>

For manual Windows installations, add the directories containing `SDL3.dll` and
`libSkiaSharp.dll` to `PATH` or place the DLLs next to the executable.

## Example

```mbt nocheck
///|
fn main raise {
  @skerry.run(
    @skerry.App(title="Counter", width=640, height=360, content=app_view),
  )
}

///|
fn app_view() -> @elements.Flex {
  let count = @reactive.signal(0)
  @elements.column().style(
    @elements.FlexStyle().spacing(12.0).padding(@foundation.Insets::all(24.0)),
  ).children() <| [
    @elements.text_of(count),
    @controls.button("Increment").on_click(fn() {
      count.update(fn(value) { value + 1 })
    }),
  ]
}
```

Declare the packages used by the counter in `moon.pkg`:

```mbt nocheck
///|
import {
  "klaseca/skerry",
  "klaseca/skerry/foundation",
  "klaseca/skerry/reactive",
  "klaseca/skerry/view",
  "klaseca/skerry/elements",
  "klaseca/skerry/controls",
}
```

The root package provides `run`, `renderers`, `App`, `current_app`,
`WindowOptions`, `ThemeMode` and `ColorScheme`. Component libraries can
import the packages they use directly and leave startup to the application.
The examples below use the following paths relative to `klaseca/skerry/`.

| Import path | Example uses |
| --- | --- |
| `foundation` | `@foundation.Insets`, `@foundation.Color`, input events |
| `reactive` | `@reactive.signal`, `@reactive.bind`, effects |
| `value` | `@value.StringValue`, `@value.BoolValue` |
| `view` | `@view.View`, lifecycle, `@view.current_theme()`, `@view.current_color_scheme()` |
| `elements` | Typed builders for layout, text, images and scrolling |
| `legacy/elements` | Constructors returning concrete views |
| `style` | `@style.Theme`, tokens and shared styles |
| `controls` | Buttons, checkboxes, radios and their styles |
| `headless` | Button and choice behavior for custom content |
| `legacy/controls` as `@legacy` | Radio groups, text inputs, Select, menus and dialogs |
| `runtime` | `@runtime.mount`, frame events and window state |
| `diagnostics` | `@diagnostics.ComputedStyle` and tree snapshots |
| `render/skia` as `@skia_render` | Image decoding and Skia renderers |

## Rendering

Extension packages are grouped by responsibility:

| Contract | Default implementation | Responsibility |
| --- | --- | --- |
| `host.AppHost` | `host/sdl` | Window management, input, event loop and resource lifetime |
| `render.Renderer` | `render/skia` | Drawing through host-provided surfaces |
| `text.TextEngine` and `text.TextLayoutSystem` | `text/skia` | Text measurement, layout and editing geometry |

`run(app)` uses SDL and the Skia CPU renderer. GPU rendering is selected through
the `renderer` argument. The host owns windows, input, presentation resources
and the event loop. The renderer factory requests a
compatible surface through `render.SurfaceFactory` before the app mounts.
You can supply a host and renderer factory independently. With imports for
`host/sdl` and `render/skia` in `moon.pkg`:

```mbt nocheck
///|
import {
  "klaseca/skerry",
  "klaseca/skerry/host/sdl" @sdl_host,
  "klaseca/skerry/render/skia" @skia_render,
}
```

The first call uses the default settings and the second enables OpenGL:

```mbt nocheck
@skerry.run(app, host=@sdl_host.run, renderer=@skia_render.raster_renderer)
@skerry.run(app, renderer=@skia_render.opengl_renderer)
```

The `text` argument selects a text-service factory independently of the renderer.
It defaults to `text_layout_system` from `klaseca/skerry/text/skia`. This adapter
depends on the text interfaces and Skia; it does not depend on a host or renderer
and works with both raster and GPU renderers. For example:

```mbt nocheck
@skerry.run(app, renderer=my_renderer, text=my_text_service)
```

The host creates the service before mounting and disposes it on exit. Each root
owns a session with separate layout and measurement caches; shared font resources
remain alive until the last session is disposed. Custom hosts pass the service to
`App::mount(text_layout_system~)` and dispose both the root and their service.

A custom service supplies `text.TextEngine` implementations for paragraph layout
and intrinsic width, and `text.TextGeometry` snapshots for caret, selection and
pointer geometry. Recorded scenes contain resolved line placements, so replay
does not call the engine. The current Skia adapter still uses simple text drawing;
shaping, font fallback and prepared glyph resources are a separate next step.

With SDL, `opengl_renderer` requires a desktop OpenGL 3.2 core context and a
Skia build with OpenGL support. Skia loads GL functions from the active SDL
context, which supports both X11 and Wayland on Linux. Set
`SDL_VIDEO_DRIVER=wayland` to select Wayland explicitly. Skia draws directly into
the window framebuffer and SDL swaps buffers. Initialization errors reach the
caller before the app mounts.

On Windows, `renderer=@skia_render.d3d12_renderer` selects D3D12. It requires a
hardware adapter and Skia built with Direct3D 12 support. See the
[Skia build guide](https://github.com/klaseca/skia-mbt/blob/main/docs/building-skia.md).
Run that build command in the `skia-mbt` repository. The SDL host owns the
DXGI swap chain and Skia paints directly into its back buffers.
Metal, Vulkan and ANGLE/D3D11 integrations are not implemented in Skerry.

Use `renderers` to select among several renderers during initialization:

```mbt check
///|
test "configure platform renderer candidates without creating a window" {
  let renderer = @skerry.renderers(
    windows=[@skia_render.d3d12_renderer, @skia_render.opengl_renderer],
    linux=[@skia_render.opengl_renderer],
  )
  ignore(renderer)
}
```

Pass that factory to `run(app, renderer~)`. Constructing the selection does not
open a window or initialize a renderer.

The active platform uses its list from `windows`, `macos`, or `linux`, if supplied.
Otherwise, it uses the shared `preferred` list, which defaults to empty. An
explicitly empty platform list goes straight to `fallback`. Skerry tries the
chosen list in order and uses the first renderer that initializes successfully.
When those attempts fail, it tries `fallback`, which defaults to
`@skia_render.raster_renderer`. If that also fails, its error reaches the caller.
The app mounts after a renderer is selected.

Fallback applies to initialization failures. Errors after mounting propagate to
the caller; they do not restart the application with a different renderer.

CPU, OpenGL and D3D12 paths have been checked on Windows. Debian checks covered
CPU and OpenGL on X11 and Wayland, including initialization fallback, using virtual
or software graphics. macOS verification is pending; the native target declaration
does not imply that every renderer has been tested on every platform.

The partial redraw path has currently been validated on Windows. Its Linux and
macOS validation is pending.

`root.rendering_info()` reports the host (`SDL`) and renderer (`Skia/CPU`,
`Skia/OpenGL`, or `Skia/D3D12`). It is available in `App.on_mount` and diagnostic snapshots.
Custom hosts can supply their own information when mounting a root.

The CPU path explicitly uses SDL's software renderer. Skia draws directly into
the damaged region of the locked streaming texture, without a second
application-owned pixel buffer or pixel readback. The texture is reused between
paints, grows in capacity steps
and can shrink when input becomes idle. Reallocation releases the old texture
after its replacement has been allocated successfully.

OpenGL and D3D12 update a preserved GPU surface and composite it into the current
window buffer, without an SDL software renderer, CPU frame upload or pixel
readback. There is one preserved surface per window, independent of dialogs and
swap-chain buffer count. Its RGBA8 pixels require about 31.6 MiB at 3840×2160,
in addition to native buffers and driver resources. It is replaced on resize and
released before the graphics context. All three paths share layout, input, styles
and scheduling.

Run the repository example with:

```sh
moon run examples/basic
```

See the [repository examples](https://github.com/klaseca/skerry#examples) for more
runnable applications. Run examples from the repository root so their relative
asset paths resolve.

## Components and primitives

`klaseca/skerry/view` owns `View`, layout, input dispatch and the shared
component lifecycle. Import `klaseca/skerry/elements` for `row`, `column`,
`stack`, `fragment`, `box`, `fill_box`, `text`, `text_of`, `image` and `scroll_view`.
These functions return typed builders implementing `@view.Content`. The elements package also
exposes the shared `FlexStyle`, `TextStyle`, `TextAppearance`, `TextStates`
and `ImageStyle` types from `klaseca/skerry/style`.

Import `klaseca/skerry/controls` for buttons, checkboxes and radios.
When mixing them with controls still being migrated, import
`"klaseca/skerry/legacy/controls" @legacy` in the same package.
Pass `@controls.button("Save").on_click(save)` directly to a container. The legacy package no longer exports a button constructor
or style.

Custom components can return a concrete builder or a `View`. Accept
`&@view.Content` for a slot that can contain either. Use `.child(...)` to
append one item or `.children(...)` for a batch. Building an existing view
preserves its identity and its single-mount restriction.

The content callbacks of `App`, `mount`, `style_scope`, `show`, `for_each`,
`popup` and `modal` build their result inside the corresponding scope.
Hidden branches stay lazy and keyed rows retain their identity.
`interactive`, `viewport` and overlay anchors accept content directly.
Apply `.debug()`, `.component()`, `.clip()` and `.translated()` directly to
builders. Each method preserves the builder type, so you can still call
`.style()` or `.on_click()` afterwards. The last translation wins. Each
`.component()` starts a new diagnostic level for subsequent `.debug()` calls.
On an existing `View` the same methods return a `View` immediately.

Most custom components can return an existing builder. For a new type,
implement `Content` to participate in composition. To support these methods
and `.disabled()`, implement `Element`, store `ViewProperties` and apply them to
the root once during construction. Expose the methods with `pub extend`.

```mbt check
///|
pub struct SaveAction {
  save : () -> Unit
  properties : @view.ViewProperties
}

///|
pub impl @view.Element for SaveAction with fn properties(self) {
  self.properties
}

///|
pub impl @view.Element for SaveAction with fn with_properties(self, properties) {
  { ..self, properties, }
}

///|
pub impl @view.Content for SaveAction with fn build(self) {
  self.properties.apply(@controls.button("Save").on_click(self.save).build())
}

///|
pub extend SaveAction with @view.Element::{disabled, debug, component, clip, translated}

///|
test {
  let action = SaveAction::{ save: fn() { () }, properties: Default::default() }
  ignore(action.debug(name="save").component("ToolbarAction"))
}
```

For interactive builders, implement `@view.Interactive` and expose the desired
handlers with `pub extend`. The usual `properties.apply(view)` installs any
configured handlers. Use `properties.apply_interactive(child, activate=...)`
for a focusable control with a built-in action. It runs the action before
the click observer and applies the shared properties once.

Call `.build()` when a low-level API requires a concrete `View`, for example
when assembling the child array for `@view.container`.

With `klaseca/skerry/elements` imported as `@elements`:

```mbt nocheck
///|
fn counter_row(count : @reactive.Signal[Int], action : &@view.Content) -> @elements.Flex {
  @elements.row().style(@elements.FlexStyle().spacing(8.0)).children() <| [
    @elements.text_of(count),
    action,
  ]
}
```

Examples using the older constructor syntax elsewhere in this guide import
`klaseca/skerry/legacy/elements` as `@elements`. Those constructors return
`View` directly.

For a fixed group with its own event boundary or painter, use
`@view.container` with `layout=Flex(Vertical)`, `Flex(Horizontal)` or `Stack`.
`@view.viewport` clips and scrolls a single child.

```mbt check
///|
fn panel(child : &@view.Content) -> @view.View {
  @view.container(
    [child.build()],
    layout=Stack,
    style=@style.BoxStyle().width(160.0).height(48.0),
    component_name="Panel",
  )
}

///|
test "a view can be passed as content" {
  ignore(panel(@elements.text("Ready")))
}
```

The default `@view.element` layout measures content inside the styled frame.
Use `layout=Intrinsic` to measure the whole surface or `layout=FillWidth(height)`
to fill the available width at a fixed height. For measured text, `layout=Text`
also passes the string from `Reactivity.with_text` to the layout engine.
For images, create one `@view.ImageContent` per leaf and attach it with
`@view.Reactivity::image`. A change in dimensions requests layout.
Replacing an image with another of the same size only requests paint.

This custom leaf uses `element` for typed styles, measurement and painting.

```mbt check
///|
test "custom measured component using view primitives" {
  let title = @reactive.signal("Badge")
  let text = @view.TextContent(title)
  let badge = @view.element(
    component_name="Badge",
    style=@style.BoxStyle().padding(@foundation.Insets::all(6.0)),
    measure=fn(context) {
      @view.text_measure(text.get(), context.font, context.text_layout_system)
    },
    painter=@view.Painter(fn(context, frame) {
      context.fill_box(frame, context.theme.resolve(@style.accent_token), 4.0)
      context.draw_text_block(
        text.get(),
        frame.inset(context.padding),
        context.font,
        context.theme.resolve(@style.on_accent_token),
        TextCenter,
      )
    }),
    reactivity=@view.Reactivity().with_text(text),
  )
  ignore(badge)
}
```

`measure` is optional. Omit it for drawing whose size comes from styles or its
parent; no intrinsic measurement callback is installed. Supply it for content
such as text whose intrinsic dimensions participate in layout.

```mbt check
///|
test "drawing sized by style" {
  let swatch = @view.element(
    style=@style.BoxStyle().width(60.0).height(30.0),
    painter=@view.Painter(fn(context, frame) {
      context.fill_box(frame, context.theme.resolve(@style.accent_token), 0.0)
    }),
  )
  ignore(swatch)
}
```

Create one `TextContent` per leaf; its identity and applied value belong to that
leaf. `TextContent` construction is cold. `Reactivity.with_text` materializes its value
for that leaf at mount; `get()` reads that value during measurement, paint or input without
pulling the producer again. `Reactivity::paint` tracks paint-only state; a custom
mount callback receives `MountContext` for layout/paint invalidation and returns
its disposer. `host.post_delayed(delay_ms, action)` uses the UI scheduler and
returns a cancellation function; cancel component-owned work in that disposer.
Component functions create their local state with ordinary signals
and capture it in callbacks; no state registration is required.

Each call to `column`, `text_input` or a custom component function creates one
`View` instance. Call the function again for an independent instance. A ready
`View` can be mounted once: placing it in two positions/roots, or mounting it after
disposal, is a programming error. Copies and decorated handles retain the same
identity and lifetime. To intentionally share application state, pass the same
external signal to separately constructed components. `show` calls its builder
again on a real branch transition; `for_each` retains instances for surviving
keys and builds fresh ones for new entries.

`ElementEvents` attaches focus, pointer, keyboard and text-edit behavior. Its
`handle_*` callbacks implement behavior; `on_*` callbacks observe it afterwards.
The constructor also accepts `disabled` sources and a `focus_entry` callback
that selects a preferred node ID within one Tab stop. These sources and callbacks
follow the same mount and context rules as the rest of the element. Custom
primitives configure availability through `element(events=ElementEvents(disabled=...))`.
Built-in controls forward their `disabled` argument into this configuration.
`interactive` preserves existing disabled state, focus grouping and behavior
while adding observers; its explicit `disabled` argument replaces the previous source.
Its optional `handle_key_down` runs before the child's keyboard behavior and
falls back to it on `KeyIgnored`; `on_key_down` observes the result afterward.
Editable components set `editable=true` and use `dispatch_change`, so default
writes are canceled after prevention, detach, disabling or a superseding proposal.
`element(component_name=...)` names a custom primitive. A composition can declare
its own virtual diagnostic boundary with `view.component("Card")`, preserving the
primitive's name and UI identity. Repeated calls add levels: a Card returning a
Column can appear as `ProfileCard → Card → Column`, with only Column in layout.
`debug(name="summary")` labels the current level. These diagnostic names select
neither styles nor behavior and do not create reactive scopes or mount lifetimes.

```mbt check
///|
test "virtual components preserve the same UI instance" {
  let body = @elements.column([]).debug(name="body")
  let card = body.component("Card")
  let profile = card.component("ProfileCard").debug(name="summary")
  assert_eq(profile.node_id_at_path([]), body.node_id_at_path([]))
}
```

Snapshots keep `NodeSnapshot.component_name` for the actual UI node and expose
its virtual levels in `NodeSnapshot.components`, outermost first. Component IDs
use a separate diagnostic namespace from UI node IDs; an inspector must retain
that distinction when expanding the virtual tree.
`Painter.with_computed_style` optionally supplies a pure diagnostic resolver.
Its `ComputedStyleContext` contains the outer `frame`, inner `content`, control
state, theme, font and applied style layers. Each component resolves its own
properties; snapshots never execute the drawing callback.

```mbt check
///|
test "pure component diagnostics" {
  let painter = @view.Painter::empty().with_computed_style(fn(context) {
    @diagnostics.ComputedStyle(
      font=context.font,
      indicator_size=context.content.size,
    )
  })
  ignore(painter)
}
```

## Images

Load or decode an image once, before constructing the UI. Both functions are
synchronous and report an `ImageError` for unreadable or invalid input:

```mbt nocheck
let photo = @skia_render.load_image("assets/photo.jpg")
// Alternatively: let photo = @skia_render.decode_image(encoded_bytes)
let selected = @reactive.signal(photo)
@elements.image(
  selected,
  style=@elements.ImageStyle().width(240.0).height(160.0).fit(Cover),
)
```

`image` accepts an Image, Signal, Computed or Binding directly. With no explicit
size it uses the image's intrinsic dimensions, subject to layout constraints.
Setting one dimension preserves the aspect ratio; setting both defines the frame.
`ImageFit::Contain` (the default) fits the whole image, `Cover` crops it to fill the
frame, and `Fill` stretches it. `.align(TopLeft)` and the other eight
`ImageAlignment` values position unused space or select which part to crop.
`ImageStyle` supports typed theme rules and reactive styles, including
`style.select(...)`, like other component styles.

An Image is an immutable shared resource with renderer-independent pixels.
Reuse the same Image across views instead of loading it again. Replacing it with
another image of the same dimensions only repaints; a different intrinsic size
requests layout. Loading and decoding never run as part of painting.
The Skia renderer reuses its native copy across frames and drops unused cache
entries after a frame. Application-held Images remain alive while referenced.
Diagnostic snapshots contain only size and placement, without retaining pixels.

Custom renderers implement `SceneRenderer::draw_image(image, placement)`;
placement supplies source and destination rectangles after fitting and cropping.
`Image::pixels()` exposes immutable, tightly packed BGRA8888 premultiplied bytes,
with dimensions and `row_bytes` available on the Image. `Image(width~, height~,
pixels)` constructs one from already decoded pixels and validates their length.

## Value sources

Properties with a fixed result type accept ordinary values, Signals, Computed
values and explicit Bindings. `disabled` uses `BoolValue`; `text`, control labels
and TextInput placeholders use `StringValue`:

```mbt check
///|
test {
  let busy = @reactive.signal(false)
  let title = @reactive.signal("Title")
  let fixed = @controls.button("Unavailable").disabled(@reactive.val(true))
  let direct = @controls.button("Save").disabled(busy)
  let derived = @controls.button("Save").disabled(@reactive.bind(() => !busy.get()))
  assert_false(fixed.build().is_enabled_path([]))
  ignore(direct)
  ignore(derived)
  ignore(@elements.text("Heading"))
  ignore(@elements.text(title))
  ignore(@elements.text(@reactive.bind(() => "Title: \{title.get()}")))
  ignore(@controls.button(title))
  ignore(@controls.checkbox().label(title))
  ignore(@controls.radio().label(@reactive.computed(() => "Option: \{title.get()}")))
  ignore(@legacy.text_input(placeholder=title))
}
```

`val(value)` describes a constant, `bind(getter)` describes a getter source,
and `signal.bind()` or `computed_value.bind()` exposes an existing reactive value
as a readonly property source. These operations do not read the getter, subscribe
or add a computed node. Each mounted consumer owns its subscription; constants
need no reactive effect. `Binding.get()` reads its producer without adding a cache.

`computed(getter)` returns a separate `Computed[T]` with a `.get()` method. It
creates one lazy cache shared by its readers, recomputing after a dependency
changes. The factory leaves the getter unevaluated until a value is needed:

```mbt check
///|
test {
  let count = @reactive.signal(1)
  let title : @reactive.Computed[String] = @reactive.computed(() => {
    "Count: \{count.get()}"
  })
  let blocked = @reactive.computed(() => count.get() < 2)
  ignore(@elements.text(title))
  ignore(@controls.button("Save").disabled(blocked))
  assert_eq(title.get(), "Count: 1")
  count.set(2)
  assert_eq(title.get(), "Count: 2")
  assert_false(blocked.get())
}
```

A Computed shares one cache even across roots. Capture model handles or Context
values when constructing a shared computation. Use `bind` for expressions that
must resolve providers separately in each mount. Disposing a consumer releases
its subscription; other consumers can keep using the same Computed.

APIs expecting a function can read a Computed through `() => value.get()`.

For a generic readonly property, accept `Binding[T]` directly. A new application
type requires no new source trait:

```mbt check
///|
test {
  let initial = @reactive.val((7, "selected"))
  let model = @reactive.signal((8, "current"))
  let direct : @reactive.Binding[(Int32, String)] = model.bind()
  let derived = @reactive.bind(() => (model.get().0 + 1, "next"))
  assert_eq(initial.constant_value(), Some((7, "selected")))
  assert_eq(direct.get(), (8, "current"))
  assert_eq(derived.get(), (9, "next"))
}
```

Custom components can use `IntValue` and `DoubleValue` for numeric properties.
IntValue accepts Int32 values and their Signal/Computed/Binding forms; DoubleValue
accepts only the corresponding Double forms. Use `12.0` for DoubleValue parameters.
Numeric conversions are explicit: for an Int32 signal, use a getter such as
`computed(() => count.get().to_double())` when a Double source is needed.
The fixed-type adapters are defined in `klaseca/skerry/reactive/value` and
re-exported by `klaseca/skerry/value`. The reactive package
provides the generic sources.

Use `bind(() => model.get())` for updates; `val(model.get())` stores a snapshot.
Callbacks and structural builders keep their function types. Writable input
values, checked/selected models and scroll offsets keep their Signal types.
Static BoxStyle parameters retain their existing types and update rules.

`text`, the labels of `button`, `checkbox` and `radio`, and the `text_input`
placeholder accept String, Signal[String], Computed[String] or Binding[String].
They store applied strings separately in each mount; equal strings remain idle
and visible changes request layout. Updating labels preserves node identity,
focus, presses and checked/selected models. Updating a placeholder preserves the
input value, caret and selection. While the input is filled, placeholder changes
do not request a frame; clearing the input displays the latest placeholder.
Layout, paint, input and snapshots of a mounted root do not call these producers.
`text_of(signal)` remains a formatting helper for `T: Show`; custom formatting
uses `text(bind(() => ...))`.

### Checkboxes and radio groups

Each mounted checkbox or standalone radio owns its state unless you pass a
writable signal with `.checked(signal)` or `.selected(signal)`. A checkbox
toggles on activation. A radio stays selected until its model changes.
Use `.on_change(...)` to inspect or cancel the proposed write.

Each build of `@headless.Checkbox::root()` starts with its own unchecked state.
Use `.checked(signal)` to share state with the application. Radio takes its
signal in `@headless.Radio::root`. Style the root
row and each part independently. The matching `Checkbox::indicator()` or
`Radio::indicator()` keeps its frame and layout when off. Its children
stay mounted and paint only while selected. Use decorative content inside
the indicator. The root handles focus and activation for the whole row.
The focus ring appears automatically on the first visible matching indicator
or track. Without one, the ring surrounds the row. Use `.focus_visible(...)` on
the part that draws the ring to customize it. The indicator and its children
are decorative. The visible indicator frame extends the owner's hit area
even when translated outside the row. Tab skips the whole part. Popups and
modals inside it stay inactive. Attach overlays to the owner instead.
For a switch use `@headless.Checkbox::track()` so the thumb stays visible in
both states. The track also follows the root's focus.
A single direct text leaf supplies the accessible name. For icons or
multiple labels, set `.accessible_name(...)` explicitly.
Both checkbox parts implement `@view.Parent` for `.child(...)` and
`.children(...)`, and `@typed.FlexStyled` for `.style(...)` and `.style_token(...)`.
See the [text size switch](../../examples/basic/text_size_switch.mbt).

```mbt check
///|
test {
  let enabled = @reactive.signal(false)
  let mark = @typed.box().style(
    @style.BoxStyle().width(10.0).height(10.0).background(@style.accent_token),
  )
  let custom = @headless.Checkbox::root().checked(enabled)
    .style(@elements.FlexStyle().spacing(8.0))
    .children([
      @headless.Checkbox::indicator()
        .style(
          @elements.FlexStyle().width(18.0).height(18.0).stroke(@style.border_token),
        )
        .child(mark),
      @typed.text("Notifications"),
    ])
  ignore(@typed.column().children([
    @controls.checkbox().label("Notifications").checked(enabled),
    custom,
  ]))
}
```

`@legacy.radio_group` calls its label factory once per option. Return a String for a
static label, or a Signal, Computed or Binding for a reactive label:

```mbt check
///|
test {
  let selected = @reactive.signal(1)
  let prefix = @reactive.signal("Option")
  ignore(
    @legacy.radio_group(selected, [1, 2], label=fn(option) {
      @reactive.computed(() => "\{prefix.get()} \{option}")
    }),
  )
}
```

The group has one Tab stop: its selected enabled option, or the first enabled
option when the value is absent or unavailable. Tab/Shift+Tab leave the group;
unmodified arrow keys move focus and propose a selection, wrapping at the ends.
Space/Enter select the focused option. A canceled proposal keeps the new focus
and the previous model value. Moving focus reveals the option in a ScrollView.
Nested activation in the group supersedes an older pending selection, including
when the nested action activates the already selected option.

`item_disabled` is an optional predicate tracked separately for each option at
mount. It can read Signals and Context; navigation, paint and snapshots use the
applied availability without evaluating the predicate:

```mbt check
///|
test {
  let selected = @reactive.signal(1)
  let unavailable = @reactive.signal(2)
  ignore(
    @legacy.radio_group(selected, [1, 2, 3], label=fn(option) {
      "Option \{option}"
    }, item_disabled=fn(option) { option == unavailable.get() }),
  )
}
```

Disabled options are skipped. Disabling a focused option moves focus to the next
available option, wrapping if needed, without changing the selected value or
emitting on_change. Empty or fully disabled groups have no Tab stop. Disabling the
group or an ancestor clears its focus. Standalone radio controls retain their
individual Tab stops. Custom hosts use View.tab_focus_paths for Tab traversal;
View.focusable_paths still lists all enabled focus targets.

Standalone `View.layout` and unmounted `LayoutState.layout/paint` sample text once
before each operation without retaining subscriptions. Persistent low-level hosts
mount reactivity and forward layout invalidation, then dispose the returned handle.
Their paint reads the applied string. A reused unmounted LayoutState still needs
invalidation when its data changes. Use UiRoot methods to run operations under
the owning root's providers. Construct a fresh View for each root.

## Editable state and change proposals

`checkbox.checked`, `radio.selected`, `radio_group.selected` and `text_input.value`
accept Signals directly. Omitting the model on a checkbox, radio or text input
gives the control its own state. Neither case requires a setter callback.

Internal state belongs to the control instance. Call its factory again to create
another control; the same View cannot be mounted in several positions or roots,
or remounted after disposal. Passing the same external Signal to separately
constructed controls shares the model value. Each text input still owns its
caret, selection, horizontal scroll and pointer selection independently.
A keyed reorder retains the instance and its state. A newly built instance uses
the external Signal's current value and initializes the input caret at its end.

Standalone View operations use that same instance. Persistent low-level hosts
call mount_reactivity before dispatching reactive properties and release its
disposer at teardown; the same mount-once rule applies. Supply its `clock` and
`post_delayed` callbacks to support timed controls; without a scheduler a bare
View keeps a steady caret.

A focused text input blinks its caret every 500 ms. Editing and caret navigation
show it immediately and restart the pause, including navigation at a boundary.
Selection and pointer dragging keep a steady caret. Blur, disabling, detachment
and disposal stop its timer; an unfocused input schedules no work. Blink ticks
request paint only and reuse layout and cached text measurements.

Optional `on_change` receives `ChangeEvent[T]` **before** the default write.
`event.value` is the proposed value; reading the model in the handler still
returns the previous value. Call `event.prevent_default()` to reject the edit
or to handle the write yourself:

```mbt check
///|
test {
  let name = @reactive.signal("")
  ignore(
    @legacy.text_input(value=name, on_change=fn(event) {
      if event.value.char_length() > 40 {
        event.prevent_default()
      }
    }),
  )
  let accepted = @reactive.signal(false)
  ignore(
    @controls.checkbox().checked(accepted).on_change(fn(event) {
      event.prevent_default()
      @reactive.batch(fn() {
        accepted.set(event.value)
        name.set("")
      })
    }),
  )
  // An observer can leave the default write to a control with local state.
  ignore(
    @controls.checkbox().on_change(fn(event) {
      println("Proposed checked: \{event.value}")
    }),
  )
}
```

Without a handler, or when it returns without cancellation, the control applies
the proposed value. A custom write needs `prevent_default()` to replace that
action. Changes apply synchronously, including successive edits in a batch.
External `Signal.set` calls and initial mount do not emit `on_change`.
Use `watch` to observe the model regardless of the source of a change.

A canceled text edit preserves the text, caret position, selection and horizontal
scroll. As with other input activity, it reveals the caret and restarts blinking.
Replacing a selection with identical text only updates selection and emits no
change proposal. A target removed, replaced or disabled during the handler
cannot apply its old default action; a nested edit supersedes the outer edit.
Availability changes inside an enclosing batch reconcile when that batch ends.
Calling `prevent_default()` after dispatch returns does not undo a completed edit.

Read `event.value` for the proposal; reading the Signal during the handler returns
the previous value. `on_submit` receives the current String directly.

## Component context

`Context[T]` is a typed key with a default value. Declare keys once, provide
values in App, and read them when building a component. Use an optional default
for required application values. Signals or model objects provide mutable state;
plain context lookup does not subscribe or make construction-time styles reactive.

```mbt nocheck
///|
let count_context : @reactive.Context[@reactive.Signal[Int32]?] = Context(None)

///|
fn application() -> @skerry.App {
  @skerry.App(
    providers=[count_context.provide(Some(@reactive.signal(0)))],
    content=app_view,
  )
}

///|
fn app_view() -> @view.View {
  let count = count_context.get().unwrap()
  @elements.text_of(count)
}
```

App installs root providers and resolves its initial theme before building content.
Each mount owns its bindings, subscriptions and cleanup. A binding may contain a
ready service handle; its resource ownership stays with the caller. The App copies
its provider list, while supplied signals and model objects retain their identity.

Use `provide([key.provide(value)], fn() { ... })` inside a component builder for
a nested override. The nearest owner wins and siblings remain independent.
The helper does not add a layout node. Without an active scope, provide is a
temporary lexical operation and cleans up on return. Build live UI providers
inside App or an explicitly managed Scope.

Input callbacks restore their component scope. Callback-created effects and
deferred work share its lifetime; dynamic branch removal stops their subscriptions.
Read a model once during construction and pass its signals to controls.
Separate View instances can share those handles while retaining their own lifetime.
Context defaults are also returned outside a live scope or after disposal.

## Themes

Theme support is built into App. `App(content=...)` defaults to `ThemeMode::System`:
SDL reads the system color scheme before building content and handles later theme
change events. An unknown scheme uses the built-in light theme while the selected
preference remains System. Applications need no theme signal, getter or effect.

`ThemeMode` is the preference (`Light`, `Dark`, `System`); `Theme` is the immutable
resolved visual value. App owns its mode and themes. To start with a fixed preference,
use `App(theme_mode=Dark, content=...)`. `app.set_theme_mode(...)` changes it for all
roots mounted by that App. Equal modes request no work; each host retains its own
system scheme. A change from the host does not overwrite the chosen preference.

Components can read the App through context and offer an optional mode selector:

```mbt nocheck
@skerry.App(content=fn() {
  @controls.button("Use system theme").on_click(fn() {
    @skerry.current_app().set_theme_mode(System)
  }).build()
})
```

`current_app()` reads the existing App from the current component context and
requires a live App scope. Lookup itself does not create a reactive subscription.
`app.theme_mode()` tracks inside effects and reactive getters such as `text(bind(...))`.
The basic example offers Light/Dark/System in its Appearance menu
and reads the current mode without managing a separate signal or provider.

`Theme` contains the default font, token assignments and concrete component defaults. Built-in and custom colors share the same token
collection. `Palette` is an input preset that fills the built-in keys, rather
than a separate color store in Theme. App and subtree scopes
accept separate `light_theme` and `dark_theme` properties. App chooses the active
variant automatically; a missing variant uses its corresponding built-in theme.
No theme bundle or selection callback is required.

```mbt check
///|
test {
  let dark = @style.Theme(
    palette=@style.Palette::dark(),
    styles=@style.Styles().add(
      @legacy.TextInputStyle()
      .surface(@style.BoxStyle().focus_visible(@style.Appearance().outline(@style.accent_token)))
      .placeholder(@elements.TextStyle().color(@style.muted_text_token)),
    ),
  )
  ignore(@skerry.App(dark_theme=dark, content=@view.empty))
}
```

App follows System by default, with no application signals or selection callback.
`current_color_scheme()` and `root.color_scheme()` report concrete Light or Dark,
independently of whether the corresponding Theme values happen to be equal.
Each root retains its own host scheme.

Styles accept both literal colors and typed theme tokens through the same setters.
Literal colors stay fixed. Token references resolve in the consuming view's
nearest theme, so one BoxStyle can be reused in several themes. `Appearance`,
component marker/caret/selection/placeholder colors and `ScrollbarStyle` accept
the same inputs. No `val`, `bind` or computed is needed for these references.

```mbt check
///|
pub let notice_color : @style.ThemeToken[@foundation.Color] = ThemeToken(
  "NoticeColor",
  fallback=@foundation.Color::rgb(r=180, g=110, b=30),
)

///|
test {
  let shared = @style.BoxStyle()
    .background(@style.accent_token)
    .color(@style.on_accent_token)
    .stroke(notice_color)
  let fixed = @style.BoxStyle().background(
    @foundation.Color::rgb(r=150, g=50, b=60),
  )
  let light = @style.Theme().token(notice_color, @foundation.Color::black())
  let dark = @style.Theme(palette=@style.Palette::dark()).token(
    notice_color,
    @foundation.Color::white(),
  )
  ignore(
    @skerry.App(light_theme=light, dark_theme=dark, content=fn() {
      @elements.column() <| [
        @controls.button("Theme color").style(@style.FlexStyle().surface(shared)).build(),
        @controls.button("Fixed color").style(@style.FlexStyle().surface(fixed)).build(),
      ]
    }),
  )
  assert_eq(dark.resolve(notice_color), @foundation.Color::white())
}
```

Custom tokens are optional: use them for shared semantic color roles. A concrete
component style already exposes its parts; configuring a part does not require
a new token. For example, CardStyle can set its border directly or reference the
built-in accent_token.

Declare custom token keys once alongside the code that owns their role and import
those keys in theme packages. Constructing a second token with the same name
creates a different key. Local assignments take priority over inherited ones.
If neither exists, the token supplies a fallback. ThemeToken is generic. The supported
value kind in this release is Color. Numeric/font references will be added with
support in their corresponding layout properties.

Token assignments compare by key and value, independently of insertion order.
ThemeToken supports hashing while retaining identity-based equality;
separately declared keys with the same name remain distinct in maps and sets.

The palette keys are `surface_token`, `control_surface_token`, `text_token`,
`muted_text_token`, `accent_token`, `on_accent_token`, `border_token`,
`selection_token`, `scrollbar_track_token` and `scrollbar_thumb_token`. They use
the same identity, assignment, lookup and fallback rules as custom keys.
`Theme()` fills them from the default light Palette; `Theme(palette=...)` fills
them from a chosen preset. Supplied `tokens=` values apply after that preset.
There is one stored collection, `theme.tokens`, and `theme.resolve(key)` reads it.
Custom keys use the literal fallback supplied at construction. Passing a resolved color
to BoxStyle stores a snapshot. Pass the key itself to follow theme changes.

Buttons, checkboxes and radio indicators also use state colors. By default,
`control_hover_token` and `control_pressed_token` derive from the current
`control_surface_token`. Pressing with the keyboard or pointer uses the same
pressed color. Checkboxes and radio indicators use `disabled_control_surface_token`,
`disabled_text_token`, `disabled_border_token` and `disabled_accent_token`
for their disabled state. These keys default to 45% of the corresponding base
color's alpha. Buttons instead apply opacity to the whole control. Override any of these keys
independently with e.g. `Theme().token(@style.control_hover_token, color)`.
Changing the hover color leaves the pressed color independent.

`theme.token(key, color)` replaces one assignment. `theme.palette(preset)` writes
the preset's built-in assignments into that same collection, retaining custom
keys, fonts and styles. Later assignments take priority:

```mbt check
///|
test {
  let red = @foundation.Color::rgb(r=180, g=40, b=50)
  let theme = @style.Theme()
    .token(notice_color, red)
    .palette(@style.Palette::dark())
    .token(@style.accent_token, red)
  assert_eq(theme.resolve(@style.accent_token), red)
  assert_eq(theme.resolve(notice_color), red)
}
```

`style_scope(light_theme?, dark_theme?, styles?, inherit_styles?=true)` is the
single subtree provider. Its content runs once, keeps node identity and adds no
layout box. Each supplied Theme replaces base defaults for that scheme. Missing
variants inherit the parent base theme for the current scheme; they never select
the opposite variant. Additional outer style declarations continue to apply.
`styles=Styles(...)` appends a later layer. Set `inherit_styles=false` to discard
outer additional declarations while retaining the selected base Theme's own Styles.

```mbt check
///|
test {
  let light = @style.Theme(palette=Palette(accent=@foundation.Color::black()))
  ignore(
    @skerry.App(content=fn() {
      @view.style_scope(light_theme=light) <| fn() {
        @controls.button("Custom light theme; inherited dark theme").build()
      }
    }),
  )
}
```

Both App and style_scope accept a plain Theme, Signal[Theme], Computed[Theme], or
Binding[Theme] through the ThemeSource conversion trait. Plain themes retain a
constant value without creating a computation. Only the selected variant's source
is read and tracked, and switching schemes releases the previous dependencies.
Sources are evaluated in the consuming lifetime, not by snapshots or painters.
A shared Binding has an independent subscription for each mounted consumer.

To derive from the parent, use an ordinary binding in the subtree's parent scope.
`current_theme()` returns the effective parent theme, including its component defaults.
When copying that whole theme, set `inherit_styles=false` to avoid appending those
same additional declarations again. Assign the binding to one variant to change
only that scheme, or to both variants for a shared transformation:

```mbt check
///|
test {
  ignore(
    @skerry.App(content=fn() {
      let font_theme = @reactive.bind(fn() {
        let parent = @view.current_theme()
        { ..parent, font: parent.font.size(18.0), }
      })
      @view.style_scope(
        light_theme=font_theme,
        dark_theme=font_theme,
        inherit_styles=false,
      ) <| fn() { @controls.button("Parent palette, larger font") }
    }),
  )
}
```

Subtree themes merge the parent's assignments with their own; the child's values
take priority for every key. A complete child Theme supplies its own built-in
colors from its initial preset, while missing custom assignments inherit. A record
update retains the copied token values. At App level, construct sources from explicit Theme values or
application models; the App establishes its root theme itself.

Theme changes preserve models, node IDs, focus, pointer capture and selection.
Effective metric/font changes request layout; color changes request paint and
retain layout/text caches. Repeating equal resolved state requests no work.
Paint, scrollbar input and computed styles share the same node theme and geometry.
`specified_style` retains token references; `computed_style` contains concrete RGBA.
A ScrollbarSnapshot similarly records the declared `style` alongside concrete
`track_color` and `thumb_color` used to paint it.

`current_theme()` reads the effective value during construction, effects and
callbacks, or defaults outside a live scope. The accessor creates no effects;
its signal read tracks when an effect is active. Custom painters receive
`PaintContext.theme` and `PaintContext.font` for their painted node.

Custom App hosts pass their initial scheme to `App.mount`, then call
`root.set_system_theme(Some(scheme))` for changes; None means unknown and resolves
to Light in System. Low-level `mount(theme=..., color_scheme=...)` does not create
an App. `root.set_theme(value)` retains its current scheme; pass `color_scheme=`
to publish both atomically. Dark Palette values alone do not infer a Dark scheme.
Custom LayoutState hosts forward `on_theme_change` to `set_theme_override` and
request a frame when it returns true; `needs_layout()` distinguishes metric changes.

Controls resolve built-in token defaults and automatic interaction feedback,
then declarations of the matching concrete type in order, then the local style.
Each declaration applies its normal properties followed by its active states.
Disabled controls apply only normal and disabled declarations. The standard
button dims its background, label and any custom children.

`CheckboxStyle` and `RadioStyle` contain `indicator: BoxStyle`, `label: TextStyle`
and an independent `marker_color`. Their `frame` sets the whole control's metrics
and shared defaults; `gap` sets the space before the label. Indicator
width and height participate in measurement and painting. TextInput has `surface`,
`text`, `placeholder`, `caret_color` and `selection_color`. Placeholder font,
alignment and state color are independent of the edited text. Unspecified part
colors use built-in tokens. Normal fonts affect layout; state overrides remain
paint-only. Radio indicators keep a rounded shape.

Box/FillBox and the SDL window background use `surface_token`; Text uses
`text_token`. Omitted scrollbar styles use track/thumb tokens with
the existing geometry defaults. An explicit `ScrollbarStyle` keeps its complete
appearance. `WindowOptions.clear` is optional: omitted clear follows the root's
surface at each SDL paint, while an explicit color stays fixed. Custom renderer
hosts continue to supply their clear color.

Custom painters receive `PaintContext.theme`. `UiSnapshot.theme` describes the
completed paint; computed styles include resolved marker, placeholder, caret and
selection colors. Snapshot reads never invoke custom painters or control getters.

### Style tokens

Use a shared `StyleToken` for rules that apply only to the elements that
request them. The name is diagnostic. Two tokens named "Action" are
independent. Direct values and palette tokens work with or without these rules.

```mbt check
///|
let action_token : @style.StyleToken[@typed.FlexStyle] = @style.StyleToken("Action")

///|
fn action(label : String) -> @headless.Button {
  @headless.Button::root()
  .style_token(action_token)
  .child(@typed.text(label))
}

///|
test {
  let rules = @style.Styles().set(
    action_token,
    @typed.FlexStyle().radius(10.0).background(@style.accent_token),
  )
  let scope = @reactive.Scope::root()
  defer scope.dispose()
  ignore(scope.run(fn() {
    @view.style_scope(styles=rules, fn() {
      action("Save").style(@typed.FlexStyle().radius(4.0))
    })
  }))
}
```

The component attaches the token once. Callers only configure the theme.
Family rules from `Styles::add` apply first. Calls to `.style(...)` and
`.style_token(...)` then apply in builder order. Each declaration
overrides only fields it supplies. To let a theme customize a component,
attach its token after the component's initial style. Put an instance
override last. In diagnostics, `TokenRule`
identifies each applied token rule by name, style family, sheet and position
in the full list of declarations. This distinguishes tokens with equal names.
Use `token.as_style()` when a nested property expects a style, as in
`flex.surface(box_token.as_style())`. This creates a reference to the rules.
The consuming element resolves them in its own scope.
An unassigned token contributes no properties. Repeated `set` calls append
rules in order. The example keeps the scoped background and uses the local
radius of 4. Use `styles.get(token=action_token)` to inspect the token's rules.

The compiler checks both the rule supplied to `Styles::set` and the token
attached to a builder. A headless checkbox accepts `StyleToken[FlexStyle]`
on its root and indicator. A text leaf accepts `StyleToken[TextStyle]`.

For a custom component, implement `@typed.FlexStyled` or `@typed.BoxStyled`
by forwarding `update_style` to the styled part. For a different style family,
store `@style.StyleLayers[S]` and forward `.style(value)` and `.style_token(token)`
to it. Pass `styles.as_style()` to the underlying view. The diagnostic
`style_layers` array lists applied declarations in order, including repeated
calls. Normal and active state fields apply together within each declaration.
A later background can therefore replace an earlier hover background.

### Inherited text properties

Containers pass the font, text color and horizontal text alignment to their
descendants. A child can override each property independently. Literal values
and theme tokens can be combined in the same style. For example, a row can use
`.color(@foundation.Color::black()).background(@style.surface_token)`.
The background and radius stay on the row.

When a hovered container changes its text color, its labels inherit the new
color without becoming hover targets. Color and alignment update during paint.
Changing the font can also require layout.

### Buttons and custom content

`@controls.button` uses the theme's control surface and text colors. Its
label doubles as its accessible name, including when a signal changes.
The factory requires a label and returns a headless button with a Text child.
Put required arguments on the factory so missing values are caught at compile time.
Use builder methods for optional configuration. For an icon or multiple text
children, supply an explicit accessible name.

Set `@controls.button_token` to style button rows in a scope and
`@controls.button_label_token` for their Text children. These rules apply
automatically. Put hover, press and focus colors on the row so the label
inherits them. An explicit label color overrides the inherited color.

In this example, import `"klaseca/skerry/elements" @typed` alongside the legacy elements.
Return a concrete `@headless.Button` from helpers so
callers can attach handlers without forwarding arguments. Each
`.style()` call adds a separate declaration. In `.style(a).style(b)`, a normal
background in `b` overrides a hover background in `a`. With `.style(a.merge(b))`,
both static styles form one declaration and its hover background wins while
hovered. Repeating an event setter replaces
its callback. Call `.build()` where a concrete `@view.View` is required.

`@headless.Button::root()` creates a focusable row with centered content.
It shows a focus ring by default. Use `.style(...)` for the surface, then append
content with `.child(...)` or `.children(...)`. Set `accessible_name` for icons. Keep the
contents decorative. Nested interactive children are unsupported.

```mbt check
///|
fn primary_button(title : String) -> @headless.Button {
  let accent = @style.FlexStyle()
    .background(@style.accent_token)
    .color(@style.on_accent_token)
  @controls.button(title).style(accent)
}

///|
test {
  let count = @reactive.signal(0)
  let add = fn() { count.update(n => n + 1) }
  let compact = @style.FlexStyle().padding(@foundation.Insets::all(4.0))
  let action = primary_button("Add")
    .style(compact)
    .on_click(add)
  let style = @elements.FlexStyle().spacing(6.0)
  let icon = @headless.Button::root().style(style).child(@typed.text("+"))
    .accessible_name("Add item")
    .on_click(add)
  ignore(@typed.row().children([action, icon]))
}
```

Both buttons activate once per click or press of Enter or Space.
Holding a key does not repeat the action. A painted node's
`semantics` reports its button name and whether it can activate. Focus and
effective disabled state live on that same snapshot. Native accessibility
bridges are still pending.

Every element can set `.accessible_name(...)` from a string or reactive value.
An explicit name overrides a label inferred from text. On an element without
a role, diagnostics report `Named` and the element keeps its focus behavior.

For custom leaves, use `.semantics(Checkbox, checked=...)` or
`.semantics(Radio, selected=...)`. Both states default to false. A painter
that calls `.with_selection()` reads the first checkbox or radio state through
`context.selected`. The indicator and diagnostics share one subscription.
Replacing the role later changes diagnostics only. Updating an explicit
accessible name alone does not request layout or paint.

```mbt check
///|
test {
  let enabled = @reactive.signal(false)
  let painter = @view.Painter(fn(context, frame) {
    if context.selected {
      context.fill_box(frame, context.theme.resolve(@style.accent_token), 3.0)
    }
  }).with_selection()
  let indicator = @view.element(
    style=@style.BoxStyle().width(18.0).height(18.0),
    painter~,
  )
  ignore(@headless.Checkbox::root().checked(enabled).child(indicator).accessible_name("Notifications"))
}
```

### Opacity

`BoxStyle`, `FlexStyle`, `TextStyle`, `ImageStyle` and state `Appearance` accept
`.opacity(value)`. Values are clamped to 0 through 1. Each primitive in the
subtree has its alpha multiplied by the accumulated opacity. Two nested
elements at 0.5 give 0.25 opacity. Overlapping shapes blend independently.
Overlays painted separately do not inherit this opacity.

Opacity affects painting only. A fully transparent element still participates
in layout, hit testing and keyboard focus. Use `.disabled(true)` to disable
interaction. Headless buttons leave the visual treatment to the caller.

```mbt check
///|
test {
  let custom = @style.FlexStyle()
    .background(@style.accent_token)
    .color(@style.on_accent_token)
    .disabled(
      @style.Appearance()
      .opacity(1.0)
      .background(@style.surface_token)
      .color(@style.muted_text_token),
    )
  ignore(@controls.button("Save").style(custom).disabled(true))
}
```

Custom renderers implement `SceneRenderer::with_opacity(opacity, draw)`.
Multiply the current opacity by the supplied value, invoke `draw()` synchronously,
then restore the previous opacity. Apply the multiplier to colors, text and images.
Use `clear` to initialize the frame. Renderers ignore it when the accumulated
opacity is below 1. Use `fill_rect` for backgrounds inside custom painters.

### Concrete component styles and defaults

Buttons, rows, columns and radio-group containers use FlexStyle.
Text inputs, checkboxes, radio buttons and text use TextInputStyle,
CheckboxStyle, RadioStyle and TextStyle respectively. BoxStyle is the reusable surface/frame fragment. FlexStyle owns
spacing/justify_content/align_items; grow/shrink/align_self describe an item and
remain in the common box fragment.

Style constructors take no arguments. Configure properties and parts through
methods, for example `TextInputStyle().surface(shared).text(label)`. Repeated
fragment setters merge their supplied fields; omitted properties stay unchanged.

```mbt check
///|
test {
  let surface = @style.BoxStyle().radius(12.0).height(44.0)
  let label = @elements.TextStyle().color(@style.text_token)
  let field = @legacy.TextInputStyle()
    .surface(surface)
    .text(label)
    .placeholder(@elements.TextStyle().color(@style.muted_text_token))
    .caret_color(@style.accent_token)
  ignore(@legacy.text_input(placeholder="Name", style=field))
  ignore(
    @controls.button("Save").style(@style.FlexStyle().surface(surface)).build(),
  )
  ignore(
    @elements.column(
      [],
      style=@elements.FlexStyle().spacing(12.0).padding(@foundation.Insets::all(16.0)),
    ),
  )
}
```

The style's concrete type selects its defaults. No class declaration, key or
registration accompanies a component. A theme contains different style types in
one ordered collection:

```mbt check
///|
test {
  let styles = @style.Styles()
    .set(@controls.button_token, @style.FlexStyle().height(44.0).radius(22.0))
    .set(@controls.button_label_token, @style.TextStyle().align(TextCenter))
    .add(
      @legacy.TextInputStyle().surface(
        @style.BoxStyle().height(44.0).radius(12.0),
      ),
    )
    .add(@elements.FlexStyle().spacing(12.0))
  ignore(
    @skerry.App(
      light_theme=@style.Theme(styles~),
      dark_theme=@style.Theme(palette=@style.Palette::dark(), styles~),
      content=fn() {
        @elements.column() <| [
          @legacy.text_input(placeholder="Name"),
          @controls.button("Save").build(),
        ]
      },
    ),
  )
  let buttons : ReadOnlyArray[@style.FlexStyle] = styles.get(token=@controls.button_token)
  assert_eq(buttons.length(), 1)
}
```

Both row and column consume FlexStyle defaults. Unrelated nominal style types
remain distinct even when their fields have the same shape. `Styles.get()` uses
its expected result type and returns original declarations in source order.
`merge` appends declarations into a new collection; repeated declarations remain
separate normal/state layers. Later normal values override earlier active states.
Local declarations follow defaults. Setters and merge preserve omitted fields
and explicit zero values.

A standalone TextStyle controls its frame and item participation. Inline label
and placeholder styles supply typography and paint states; their component's
surface/frame controls outer layout. Indicator size, choice gap and placeholder
font participate in measurement. Appearance/TextAppearance state overrides remain
paint-only.

`style_scope(styles=...)` appends defaults for a subtree while following its
parent's font, tokens and Light/Dark selection. A nested scope can override either
scheme or set inherit_styles=false to isolate inherited defaults:

```mbt check
///|
test {
  ignore(
    @skerry.App(content=fn() {
      @view.style_scope(
        styles=@style.Styles().set(
          @controls.button_token, @style.FlexStyle().radius(12.0),
        ),
      ) <| fn() { @controls.button("Save") }
    }),
  )
}
```

Custom and built-in component styles share StyleSpec: Eq, Debug and a required
merge method. Parameterless constructors start with unset fragments; field setters and merge
compose explicitly supplied properties, preserving omitted fields and zero values.
Empty styles derive Default from their fields; constructors delegate to Default::default(),
so adding a field does not require updating the constructor. Styles with configured
defaults, such as ScrollbarStyle, implement Default explicitly.
A composition implements merge for its fields and projects them into ordinary style arguments:

```mbt check
///|
#derive(Eq, Debug, Default)
pub struct CardStyle {
  surface : @elements.FlexStyle
  title : @elements.TextStyle
}

///|
pub fn CardStyle::CardStyle() -> CardStyle {
  Default::default()
}

///|
pub fn CardStyle::surface(
  self : CardStyle,
  value : @elements.FlexStyle,
) -> CardStyle {
  { ..self, surface: self.surface.merge(value), }
}

///|
pub fn CardStyle::title(
  self : CardStyle,
  value : @elements.TextStyle,
) -> CardStyle {
  { ..self, title: self.title.merge(value), }
}

///|
pub impl @style.StyleSpec for CardStyle with fn merge(self, other) {
  {
    surface: self.surface.merge(other.surface),
    title: self.title.merge(other.title),
  }
}

///|
pub extend CardStyle with @style.StyleSpec::{
  merge,
  root_style,
  metrics,
  select,
}

///|
pub extend CardStyle with Eq::{equal, not_equal}

///|
pub extend CardStyle with Debug::{to_repr}

///|
pub fn card(
  title : String,
  body : @view.View,
  style~ : CardStyle,
) -> @view.View {
  @elements.column(
    [@elements.text(title, style=style.select(s => s.title)), body],
    style=@elements.FlexStyle()
      .padding(@foundation.Insets::all(12.0))
      .merge(style.select(s => s.surface)),
  )
}

///|
test {
  let style = CardStyle()
    .surface(@elements.FlexStyle().padding(@foundation.Insets::all(16.0)))
    .title(@elements.TextStyle().color(@style.accent_token))
  ignore(
    @skerry.App(light_theme=@style.Theme(styles=@style.Styles().add(style)), content=fn() {
      card("Title", @elements.text("Body"), style=CardStyle())
    }),
  )
}
```

`select` preserves the dependency between a composite style and its typed child
style. It creates no View and does not rebuild the component. Rule lookups are
shared by concrete family; unrelated font/token/theme changes do not re-run pure
selectors. Signal reads inside a selector are tracked by its mounted consumer.
Paint and snapshots read materialized data and never invoke selectors.

Compose a component's base before its incoming projection, as in `card` above.
The child's own family rules apply first, then the base, projected component
rules and projected local arguments, in that order. For example, CardStyle.surface
from a theme can override the base padding of 12; an explicit zero wins too.
Reversing merge puts the base last and makes it override the projection.
Plain and computed value fragments merge normal/state fields within a declaration;
projections preserve separate declarations, so a later normal value still wins
over an earlier active state.

Materialized `StyleDeclaration.origin` records local/binding sources, theme lookup
sheet and rule indices, and projection types. It carries data only and does not
affect priority or value equality. A sheet identifies the effective lookup provider,
including inherited rules; it does not identify the original defining scope.
Opaque selectors do not expose field names such as `title` automatically.

Numeric bounds, grow/shrink and flex spacing accept constants, Signal[Double],
Computed[Double] or Binding[Double] directly. An entire built-in style can use
its `computed` constructor:

```mbt check
///|
test {
  let width = @reactive.signal(120.0)
  let spacing = @reactive.computed(fn() { width.get() / 10.0 })
  let style = @elements.TextStyle::computed(fn() {
    @elements.TextStyle().color(
      if width.get() > 100.0 {
        @foundation.Color::white()
      } else {
        @foundation.Color::black()
      },
    )
  })
  ignore(
    @elements.column(
      [
        @elements.text("Live", style~),
        @elements.box(style=@style.BoxStyle().width(width).height(24.0)),
      ],
      style=@elements.FlexStyle().spacing(spacing),
    ),
  )
}
```

A plain custom composite can select its fields using only StyleSpec. To receive
a projection as that custom type, or provide its own computed constructor, opt
into SourceStyle: add one optional StyleSource[Self] field, implement
StyleSpec.split_source and SourceStyle.with_source, and wrap the existing
field-wise merge with merge_sources. These are whole-type hooks; no property
keys, field descriptors, generated getters, codecs or code generator are needed.
The examples/theming/CardStyle stays a plain composite; it needs no source hooks.
As with regular Computed, a whole-style computed shares one cache. Capture model
handles for shared computations; use Type::bind(bind(...)) for expressions that
must read providers separately in each mounted consumer.

Leaf style implementations can override StyleSpec.root_style for common root
properties and metrics for extra intrinsic dimensions/fonts. Component-specific
paint data stays in the concrete type, beside its factory and painter. StyleSpec
requires merge and has no payload codec or registration methods. StyleDeclaration retains the
concrete value; get() retrieves it by its expected type. Storage uses a private
runtime type boundary, covered by native debug and release tests.

The examples/theming package contains the complete CardStyle and component,
separate light/dark theme functions and App configuration.
Theme updates preserve models, node IDs, focus and selection.
Color changes request paint. Effective metric changes request layout.

```sh
moon run examples/theming
```

A theme package imports the component style types and returns ordinary Theme
values. An existing app connects them directly:

```mbt nocheck
App(light_theme=@material.light(), dark_theme=@material.dark(), content=app_view)
```

## Control states

`Appearance` is the shared visual fragment for normal styles and control states:
background, text color, radius, stroke and outline. Compose the normal appearance with
`BoxStyle().appearance(fragment)`. The `background`, `color`, `radius`, `stroke` and `outline`
setters override individual fields. Combine existing styles with `BoxStyle.merge`;
only explicitly supplied fields in the later style override earlier values.

```mbt nocheck
///|
let surface = @style.Appearance()
  .background(@foundation.Color::accent())
  .radius(6.0)

///|
let base = @style.BoxStyle().appearance(surface).width(120.0)

///|
let adjusted = base.background(@foundation.Color::black())

///|
let combined = base.merge(
  @style.BoxStyle().appearance(
    @style.Appearance().stroke(@foundation.Color::white()),
  ),
)
// Both derived styles preserve base's radius and width.
```

Buttons, checkboxes, radio buttons (including radio groups), text inputs and Select have
hover, pressed, focused and disabled appearances. Use paint-only overrides on
`BoxStyle`; their colors, radius, stroke and outline do not change layout or hit geometry:

```mbt nocheck
///|
let button_style = @style.FlexStyle().background(@foundation.Color::accent())
  .stroke(@foundation.Color::black(), width=1.0)
  .hovered(
    @style.Appearance().background(@foundation.Color::rgb(r=40, g=130, b=230)),
  )
  .focus_visible(@style.Appearance().outline(@style.accent_token))
  .pressed(
    @style.Appearance().background(@foundation.Color::rgb(r=20, g=90, b=180)),
  )
  .disabled(
    @style.Appearance()
    .background(@foundation.Color::rgb(r=220, g=225, b=235))
    .color(@foundation.Color::rgb(r=100, g=110, b=125)),
  )
```

Built-in buttons, text inputs, checkbox/radio indicators and the Select field
share one focus outline: the current theme's `accent_token`, width 2 and offset 2,
in logical UI units. It surrounds the surface without replacing its stroke,
background or text color. Changing a normal border no longer removes the focus
indicator. A pointer press hides the ring. A recognized key press restores it,
even when focus stays on the same control. Pointer movement preserves the
current mode. Disabled controls have no automatic focus outline.

`.focused(...)` applies to the focus owner for both pointer and keyboard input.
`.focus_visible(...)` applies to the part showing the keyboard focus cue.
For example, a checkbox row keeps `state.focused` while its indicator receives
`state.focus_visible`. The indicator stays out of the tab order.
Select options and menu items use background feedback for navigation without a
default outline. Menus opened with the mouse wait for hover or keyboard navigation
before highlighting a row.

Customize it through the existing state API:

```mbt check
///|
test {
  let focus = @style.Appearance().outline(
    @style.accent_token,
    width=3.0,
    offset=1.0,
  )
  ignore(@controls.button("Save").style(@style.FlexStyle().focus_visible(focus)))
  ignore(
    @legacy.text_input(
      style=@legacy.TextInputStyle().surface(@style.BoxStyle().focus_visible(focus)),
    ),
  )
  let hidden = @style.Appearance().outline(@style.accent_token, width=0.0)
  ignore(
    @controls.button("Custom focus").style(@style.FlexStyle().focus_visible(hidden)).build(),
  )
}
```

`Appearance.outline` and `BoxStyle.outline` also work in normal/state fragments.
Offset measures the gap from the surface edge to the outline's inner edge;
negative offsets inset it. Outlines do not reserve space and remain subject to
ancestor/window clipping. When the part drawing the focus ring has its own
`.clip()`, a nonnegative outline offset moves the ring inside the frame.
Explicit negative offsets are preserved. Leave room in container padding or spacing for an
outside outline. Primitives retain their explicit styling: for example, interactive
text can use `TextStyle().frame(BoxStyle().focus_visible(focus))` with the same appearance.

Enabled controls first resolve component defaults for active states. Buttons,
checkboxes, radio indicators, Select options and menu items also
adjust their default background on hover/press: dark colors become lighter and
light colors become darker, preserving alpha. This follows the resolved color,
including custom token values. Text inputs and the Select field keep their
background steady; their border indicates hover and the outline indicates focus. Text input text
colors also stay steady while hovering, focusing and selecting text.
Explicit base properties then apply, followed by explicit
active-state overrides in order: hovered,
focused, focus_visible, pressed. Unset fields preserve the earlier result. A background set on
the base stays literal on hover/press; set state backgrounds for custom feedback.
Explicit hover properties also survive focus/press defaults, until an explicit
later-state property overrides them.

Disabled controls, including descendants of a disabled ancestor, start with
their disabled defaults. The standard button applies 0.45 opacity even when
you customize its background and label colors. Set the disabled opacity to
1.0 to display custom disabled colors at their original alpha.
Checkboxes, radio buttons and legacy controls fade explicit base colors to
45% of their original alpha before applying explicit disabled overrides.
Other state overrides do not participate. `stroke(..., width=0.0)` hides only the surface stroke.
Use `outline(..., width=0.0)` to hide the separate outline on the base or a state.
Checkbox/radio background, stroke and outline apply to the indicator, and `color` applies
to the label. Radius applies to buttons, checkbox indicators and text inputs;
radio radius follows the indicator size. The text input placeholder keeps its separate
default color. `BoxStyle.merge` merges each state's explicitly set fields.
Repeated `hovered`, `pressed`, `focused`, `focus_visible` and `disabled` calls use the same rule:
independent properties accumulate, and the last explicitly supplied value wins.
An empty `Appearance()` preserves earlier overrides.

```mbt nocheck
///|
let base = @style.BoxStyle().hovered(
  @style.Appearance().background(@foundation.Color::accent()),
)

///|
let extended = base.hovered(@style.Appearance().color(@foundation.Color::white()))
// Both hover background and text color are retained.
```

An unset property in a merge patch means "keep the previous value". An empty
`BoxStyle()` does not reset explicit width/height to auto or remove state overrides.

Interaction state belongs to each View instance in its owning root. A pointer
press stays captured when dragged outside, but its pressed appearance clears until the
pointer returns. Release activates only over the same live target. Focus loss,
removal, disabling and cancellation end the press. Enter/Space activation retains
key-down semantics, with its pressed appearance lasting until matching key-up or
blur. Custom painters receive `PaintContext.state`; `PaintContext.focused` remains
available. Snapshots expose the last painted `NodeSnapshot.state` and the same
resolved palette used by the painter.

Custom hosts should send `pointer_move` even without capture, `pointer_leave` when
the pointer leaves the host, `key_up` when releasing a key, and `focus_lost` on
window blur. Mouse leave clears hover and preserves capture. The SDL host
handles these events. `pointer_move`'s return value still reports capture dispatch;
hover updates can request a frame even when it returns false. Repeated moves
inside one target do not request frames, and states need no polling or timers.

## Typography

`Theme.font` supplies the default `FontSpec` for text, button labels, checkbox and
radio labels, and text input values and placeholders. Configure it in an App's
light/dark themes or a `style_scope(light_theme=..., dark_theme=...)` subtree. The default remains 16px.

```mbt check
///|
test "theme and inherited fonts" {
  let body = @foundation.FontSpec::default().size(18.0)
  let app = @skerry.App(
    light_theme=@style.Theme(font=body),
    dark_theme=@style.Theme(font=body, palette=@style.Palette::dark()),
    content=fn() {
      @elements.column([
        @elements.text("Inherited 18px body"),
        @elements.column(
          [
            @elements.text("Inherited 24px section"),
            @controls.button("Also 24px").build(),
            @elements.text("Local override", style=@elements.TextStyle().font(body)),
          ],
          style=@elements.FlexStyle().font(body.size(24.0)),
        ),
      ])
    },
  )
  assert_eq(app.options().title, "Skerry")
}
```

The closest explicit `BoxStyle.font` wins. It applies to descendants, including
through ScrollView, Stack, dynamic branches, keyed entries and themed subtrees.
Without an explicit ancestor font, the closest theme supplies its default.
A scoped theme can retain its parent's colors and change just the font:

```mbt nocheck
let large = @reactive.signal(false)
let font_theme = @reactive.bind(fn() {
  let parent = @view.current_theme()
  { ..parent, font: parent.font.size(if large.get() { 22.0 } else { 16.0 }), }
})
@view.style_scope(
  light_theme=font_theme,
  dark_theme=font_theme,
  inherit_styles=false,
) <| fn() {
  @elements.column([@elements.text("Body"), @controls.button("Action").build()])
}
```

Font changes recompute measurement and layout without rebuilding components or
resetting their state, focus, text or selection. Paint, caret hit testing and
`computed_style.font` use the same resolved font. Measurements for previous fonts
remain cached. Changes limited to palette/appearance retain layout. The basic
example includes an interactive text-size control.

`FontSpec` currently describes size. The text service owns measurement fonts;
the renderer owns its drawing fonts.
Inherited font does not scale explicit pixel dimensions, padding or indicators.
Containers' colors and text alignment do not inherit.

## Where style properties apply

Common fragments contain geometry, appearance, inherited font defaults and item
participation. Concrete component styles determine how their parts consume these
fragments. Container arrangement belongs to FlexStyle.

| View | Style | Parts and layout |
|---|---|---|
| Text | TextStyle | Font/color/alignment, frame padding and item bounds |
| Box/FillBox | BoxStyle | Surface and frame properties |
| Row/Column | FlexStyle | Surface/frame, spacing and child arrangement |
| ScrollView | BoxStyle | Viewport surface/padding; child controls content layout |
| Image | ImageStyle | Frame and surface, image fitting and alignment |
| Button | FlexStyle and TextStyle | `button_token` and `button_label_token` |
| Checkbox/Radio | CheckboxStyle/RadioStyle | Frame, label, indicator size/appearance, gap and marker |
| TextInput | TextInputStyle | Surface, edited text, placeholder, caret and selection |
| Select | SelectStyle | Field, label/placeholder, floating list, option and selected option |
| Menu | MenuStyle | Floating surface, command/submenu rows and separators |
| Dialog | DialogStyle | Panel surface and full-window backdrop |

Stroke is an overlay and reserves no layout space. Containers can draw an outline
without a background; radius rounds the painted surface, without clipping children.

`grow`, `shrink`, min/max bounds and `align_self` apply to styled built-ins through
the shared layout adapter. `justify_content` and `align_items` apply to Row/Column.
The host owns root allocation. `stack` and `fragment` overlap their children and
have no `style` argument. Custom leaves created with `element` accept a concrete
`style` and participate in the shared layout and style contracts.

## Keyed lists

`for_each(items, key, render)` retains each entry's view and local state when its
key is reused or reordered. The render callback receives a reactive getter
(`() -> T`) for the current entry, so a changed value with the same key can update
both text and event callbacks:

```mbt nocheck
///|
fn list_view() -> @view.View {
  let entries = @reactive.signal([(1, "First"), (2, "Second")])
  @elements.column([
    @view.for_each(fn() { entries.get() }, fn(entry) { entry.0 }, fn(entry) {
      @view.interactive(@elements.text(@reactive.bind(fn() { entry().1 })), on_click=fn() {
        println(entry().1)
      })
    }),
    @controls.button("Update").on_click(fn() {
      entries.set([(2, "Second updated"), (1, "First")])
    }).build(),
  ])
}
```

Use `entry()` to read the value, and read it inside `text(bind(...))`, `show`, or an event
callback when subsequent updates matter. A value captured once while building
the entry remains a snapshot. Keep keys unique for identity to follow each item;
repeated keys are matched in occurrence order and their state follows that order.

## Reactive lifetimes

Subscriptions created in the `mount` builder belong to that root. Each visible
`show` branch and each `for_each` entry owns its `effect`, `watch` and
`render_effect` subscriptions. Hiding a branch, removing an entry or disposing
the root stops those subscriptions. Showing the branch again creates a fresh
lifetime; updating or reordering an entry with the same key preserves its
subscriptions. Roots have independent lifetimes.

`on_cleanup` registers with the current reactive scope: the root builder, a
`show` branch, a keyed entry or an open popup session. Cleanup runs when that
scope is disposed. Ordinary component function calls and `View.component` metadata
do not create separate scopes. Inside an effect, cleanup runs before the next
execution and at final disposal. Each registration runs once, and signal reads
in cleanup do not subscribe the effect. Effect and cleanup callbacks keep their original scope
even when another component triggers the update. Descendant scopes finish
cleanup before their parent.

Effects and watches return an idempotent disposer for early cancellation.
Effects created outside a UI scope require manual disposal. Registering
`on_cleanup` outside a component or effect has no lifetime to attach to.

On native, `effect` and `render_effect` run immediately on creation and
synchronously after dependency changes. `watch` records its initial value and
calls its callback with `(new_value, old_value)` on subsequent changes.
`batch` defers dependent reruns until the outermost batch finishes; it does not
delay the initial execution of a newly created effect. UI state and reactive
callbacks run on the UI thread. Layout and painting occur when the host
processes the resulting dirty root.

## Frames and diagnostics

The SDL host processes queued input and synchronous reactive updates before
layout, paint and presentation. Requests accumulate in `DirtyState`: layout
takes priority over paint, and multiple updates can be rendered in one frame.
An update during measurement or painting requests a following frame. Calling
`paint` recursively also requests a following frame.

When there is no pending work, the host waits for an SDL event without a
periodic polling timeout. On expose, the raster surface presents the cached frame
and the OpenGL and D3D12 surfaces composite their preserved scene into the current
back buffer. SDL window-event
watches can render synchronously during a platform modal resize loop. Before waiting,
the host finishes pending texture shrinking. Disposing the root cancels
pending frames and stops the application loop.

Native Skia renderers record drawing commands and compare them with the previous
successful scene. They reconstruct only the damaged region, including its clear,
background and intersecting overlays. Removed or moved content damages its old
and new bounds. Clips, stroke extents and a physical-pixel antialiasing fringe
are included; text conservatively uses its effective clip to include glyph overhang.
When command counts match, unchanged commands between edits do not enlarge the
damage region. Moving hover between buttons can update their bounds without
including the unchanged text between them. Insertions and removals retain a
conservative comparison of the changed command range.
An unchanged scene does not require rasterization. The first frame, resize, scale
change or lost target contents requires a full redraw. Final window composition
still covers the full back buffer, whose old contents are not guaranteed.

Scene recording retains command blocks for mounted elements. A local paint or
layout invalidation refreshes the source element and its descendants. Unaffected
painters reuse their recorded commands when frame, padding, font, theme, concrete
styles, control state, viewport and surrounding clip sequence still match.
Typing or blinking in a dialog can reuse painters for its heading and background.
An index of the current projected tree tracks parents and floating-layer paths.
It is rebuilt when geometry changes and drops removed nodes. Detach invalidates
the node's own commands and its ancestors' blocks. Scene blocks contain drawing
values and image resources, without retaining paint callbacks or reactive scopes.

Painters should describe drawing. Track external paint state with
`Reactivity::paint` or invalidate through `MountContext`. `root.mark_paint_dirty()`
refreshes every painter, including manually managed state. An `after_present`
frame request also refreshes painters. An explicit recording
on a clean root also samples manual state. Direct `root.paint(...)` always calls
painters and remains a full reference path. Invalidations during paint belong to
the following frame and cannot be overwritten by a completed cache recording.

Recording and input share one cached geometry projection per LayoutState for a
mounted tree. Caret ticks, hover, focus and painter-only updates reuse it without
rebuilding frames, clipping, scrollbars or resolved style contexts. Layout/size,
scroll offsets, applied styles, themes, disabled state and tree attachment changes
refresh the projection. Geometry changes during a painter cannot publish a stale
snapshot. The cache stores only the latest projection and is cleared on disposal.
Unmounted operations and explicit full paint invalidation build fresh geometry.

Painter-only updates rebuild changed branches and their ancestors. Other branches
reuse complete command blocks without visiting their descendants. Changes to focus,
hover and presses invalidate both previous and new targets' ancestor paths. Floating
layers retain their separate paint order. An unchanged pointer and projection also
reuse the painted hover target.

Scenes keep a tree of shared blocks instead of copying descendants into each
parent. Damage comparison skips shared blocks, and replay culls whole blocks outside
the damaged region. Structural edits can compare unmatched command ranges. The
flat image resource list is rebuilt from image-bearing blocks, visiting each shared
block once. Materializing text/image values and final window composition remain
separate work. Caret blinking damages just its bounds plus the antialiasing fringe.

For custom renderers, `root.record_scene(size~, clear~)` returns an immutable
`Scene` using the same layout and diagnostic lifecycle as `root.paint`.
`scene.damage(previous)` returns conservative logical bounds; round them outward
to physical pixels, including the antialiasing fringe, before `scene.replay`.
Replay preserves drawing order and nested clips, reusing shared clip prefixes
between commands and restoring the caller's clip stack afterward.
Scenes contain values and image references, without live views or callbacks.
Keep the last successful scene and release it on renderer disposal or invalidation.

Custom recording hosts can use `LayoutState::record_scene` and forward
`View.mount_reactivity(on_paint_change=...)` to
`state.invalidate_paint(node_id=id)`. Omitting the ID invalidates all recorded
painters. Forward layout changes through `invalidate_node(view, id)` as usual.
Forward `on_node_detach` to `invalidate_paint(node_id=id)` to release its entry
before the next recording.
Unmounted views record fresh commands. For independent command caching outside
the view tree, `SceneRecorder::record_fragment(draw)` captures a `SceneBlock`
without retaining `draw`. Blocks can contain other blocks without copying their
commands or aggregating image lists at every level. `reuse_fragment(block)` appends it under the
same viewport and exact clip sequence; otherwise it returns false and the
caller records a fresh block. Changed drawing data also requires a fresh block.

```mbt check
///|
test "cache an independent block of drawing commands" {
  let size = @foundation.Size(width=120.0, height=60.0)
  let first = @foundation.SceneRecorder(size)
  let block : @foundation.SceneBlock = first.record_fragment(fn() {
    @foundation.SceneRenderer::fill_rect(
      first,
      @foundation.Rect(x=10.0, y=10.0, width=20.0, height=20.0),
      @foundation.Color::black(),
    )
  })
  let before = first.finish()
  let second = @foundation.SceneRecorder(size)
  assert_true(second.reuse_fragment(block))
  assert_eq(second.finish().damage(before), None)
}
```

Custom hosts call `Renderer::invalidate()` whenever preserved target contents
are lost, including texture replacement at unchanged viewport dimensions. A
`RasterSurface::with_pixels(region, scale, draw)` callback supplies writable
physical pixels for the requested `PixelRect`, preserving pixels outside it.
The locked region must be fully reconstructed; its previous bytes are unspecified.

`UiRoot::frame_stats()` returns cumulative `layout_count`, `paint_count` and
`present_count`, plus `presented_frame`. Layout cache reuse does not increase
`layout_count`; the count includes computations requested by hit testing.
`paint_revision()` returns the completed paint count used to label host buffers.
`presented_frame` identifies the buffer most recently presented by the host,
which can be older than the latest painted frame. Presenting a cached frame
increases `present_count` without increasing `paint_count`.

`observe_frames(callback)` attaches one observer, replacing the previous one.
It reports `Invalidated(DirtyState)`, `Painted(FrameStats)` and
`Presented(FrameStats)`. Statistics contain copied values; reading them does
not request a frame. Callbacks run untracked in an independent scope, and
nested notifications are suppressed. The returned disposer detaches that
registration; root disposal also releases it. Without an observer, event
snapshots are not built.

`frame_stats()` includes root totals for `layout_count`, `layout_pass_count` and
`text_measure_count`. A layout computation can run several Crater passes to resolve
wrapped heights. Text measurements count actual `TextMetricsProvider` calls, not
text nodes or layout requests; wrapping can invoke the provider many times.
Provider internals and renderer-native work outside this contract are not counted.
Each mounted root has an independent text measurement session, even with a shared
metrics provider. Counts also include work requested by input. Counters use the same
wrapping `Int32` behavior as the existing frame counters.

`last_paint: PaintStats?` contains counts for the last completed root paint call,
identified by `paint_count`; it is `None` before the first paint. Earlier input
layout is in the root totals but not in this paint's counts. Paint-only updates
reuse layout; each paint rebuilds its frozen geometry/style projection and text
paint can still measure text. Statistics reflect that work
rather than assume it was cached. Only the latest small value record is retained,
and previously captured records remain readable after updates/disposal.

Pass `timings=true` to `observe_frames` to enable `last_paint.layout_ms` and
`paint_ms` using the root's monotonic millisecond clock. Layout time includes tree
construction, text measurement and reflow. Paint time includes clearing, geometry
projection, drawing and its text work, excluding layout. With native scene
recording, drawing here means command recording; damage comparison, replay,
rasterization and GPU composition happen afterwards and are not included.
Observer delivery, scheduling, present and
host-internal asynchronous work are outside these timings. A cached layout
contributes zero layout time. Nested layout work is timed once.

```mbt nocheck
///|
let stop = root.observe_frames(
  fn(event) {
    if event is @runtime.Painted(stats) && stats.last_paint is Some(paint) {
      println("layout: \{paint.layout_ms}, paint: \{paint.paint_ms}")
    }
  },
  timings=true,
)
```

Timing is disabled by default. Detachment, replacement without `timings=true`
and root disposal stop profiling clock reads. A registration change during paint
leaves that paint's timings `None`, rather than publishing partial durations.
Attaching/detaching or reading diagnostics keeps idle roots idle; clocks run
untracked and reads never call metrics, application getters or the clock.
Repeated present changes only present totals, retaining the last paint's record;
`last_paint` belongs to `paint_count`, even when `presented_frame` labels an older
buffer. Hosts should use those labels to correlate painted and presented data.

### Text caches

Each text session retains two LRU caches: metrics by `(text, FontSpec)` and layout
by `(text, FontSpec, max_width)`. Layout and paint share the mounted root's session;
caret hit testing uses it too. Text, font and width changes select matching entries,
and ordinary geometry invalidation keeps useful text data. Roots and standalone
sessions have independent caches, counters and policies.

Limits are 256 metric entries and 64 layout entries, each with a 256 KiB accounted
payload budget. Payload covers UTF-16 strings, caret doubles and line values;
fixed records, map/allocator overhead and transient computation/results are
outside this accounting. Both entry counts and retained payload are bounded.
Oversized entries are used without retention and do not flush useful cached data.
LRU eviction may make a later request measure again. Cold wrapping/shaping costs
are not eliminated by caching, and this does not introduce grapheme/bidi shaping.

`FrameStats.text_cache` exposes `enabled`, cumulative `measure_hits`/`layout_hits`
and `evictions`, current `measure_entries`/`layout_entries` and `payload_bytes`.
`text_measure_count` still counts actual provider calls, excluding cache hits.
Read/observe diagnostics does not access cache entries or change their LRU order.
Public result arrays are copied independently of retained metrics/layout data;
changing `lines` or `caret_positions` cannot corrupt future cache hits. Caches
retain text/font/value data, with no node, scope, callback or native pointer entries.

Caching is enabled by default and assumes stable provider metrics for text/font.
For a provider whose results depend on changing external state, use
`TextLayoutSystem::from_metrics(provider, cache=false)`. A standalone session can
change its policy with `set_cache_enabled`; new sessions inherit the current policy,
while already mounted sessions keep their own. Caches do not track reactive reads
made inside a provider or infer resource changes.

After external font/scale resources change, call `root.invalidate_text()`: it clears
text caches, invalidates geometry and requests a frame through normal scheduling.
Repeated invalidations coalesce. Standalone systems use `clear_cache()`; custom
hosts using `LayoutState::clear_text_cache()` also invalidate their geometry.
Clearing preserves cumulative counters and prevents in-flight pre-clear results
from being stored. Unmount releases retained text/geometry and disables further
cache filling by in-flight work. Old diagnostic values remain readable.

Custom hosts use `needs_frame()` and `is_disposed()` to control their loop.
After successfully presenting a buffer, call `record_present(frame)` with
the `paint_revision()` captured for that buffer.

## Diagnostic snapshots

`UiRoot::snapshot()` returns an immutable `UiSnapshot` for a consistent completed
paint, or `None` when the root is disposed, has pending frame work, has not painted
yet, is delivering actions/present callbacks, or its layout changed since paint.
Reading never computes layout, calls application getters or requests a frame.
Repeated reads use the cached projection and do not add reactive subscriptions.

Selection uses `(snapshot.root_id, node.id)`. Keyed reorder preserves node IDs;
newly constructed instances receive fresh IDs. Logical `fragment`, `show` and
`for_each` regions remain visible. `tree.nodes` is a read-only preorder list with
explicit parent and child IDs, component names, frame/content geometry,
padding/border, effective clips, scroll viewport/extent/offset and input capabilities.
Geometry uses the same projection and root coordinates as
paint and input. Disabled state includes ancestors; focusable/hit-testable flags
describe each node's own capabilities. Interactive decorators preserve identity
and the underlying element's component name.

`snapshot.frame.paint_count` identifies the painted tree. `presented_frame` and
`present_count` record the host's present state at capture time; a host can still
be showing an earlier buffer. Returned values contain no callbacks, signals,
native pointers or live nodes, and remain readable after removal/root disposal.
The root retains no snapshot history.

`observe_snapshots(callback)` attaches one observer and returns an idempotent
disposer. It immediately delivers an available snapshot, then delivers after each
consistent paint's `Painted` notification. Values are captured before that frame
observer can mutate the application. Paints invalidated during measurement or
drawing do not publish a mixed snapshot; a subsequent consistent paint does.
Cached presents do not duplicate tree notifications; use `observe_frames` for
present updates. Replacing/detaching the observer disposes its independent scope.
Callbacks run untracked, and nested painting/action/present delivery is blocked.

Attachment, reads and detachment keep idle roots idle. Without an attached
observer or explicit query, no diagnostic tree is built. Neutral value types live
in `klaseca/skerry/diagnostics` and support an optional inspector addon.
Inspector UI, detailed invalidation
traces and additional phase timings are subsequent steps.

### Component boundaries and diagnostic metadata

`View::component(name)` adds a named virtual component boundary before passing the
result to a parent or mounting it. The name is a required positional argument.
Each call creates a distinct diagnostic boundary, including repeated equal names.
The returned view retains the same UI node, children, layout, input and lifetime.
There are no extra reactive owners, callbacks or layout nodes.

`View::debug(name=..., source=...)` sets static values on the current level:
the outermost component when present, otherwise the underlying UI node. Omitted
fields preserve existing values; specified fields replace them. It returns a new
decorated handle, leaving the original handle's metadata unchanged. The same
mount-once rule applies to all aliases. `interactive`, `stack` and structural
decorators preserve metadata, including on custom controls.

```mbt nocheck
///|
let save = @controls.button("Save").debug(
  name="save button",
  source=@diagnostics.SourceLocation(file="src/editor.mbt", line=42, column=5),
)

///|
let card = @elements.column([])
  .debug(name="body")
  .component("Card")
  .debug(name="summary")
```

In this card, the actual Column has `debug_name=Some("body")`. Its first
`components` entry has `name="Card"` and `debug_name=Some("summary")`. A later
`.component("ProfileCard")` adds an outer level while retaining both values.
ComponentSnapshot records contain only stable diagnostic IDs, names, labels and
source tags. Their containing NodeSnapshot supplies geometry and UI parent/child
links; virtual levels have no independent styles, input or layout box.

`SourceLocation` stores the file path as provided and uses one-based line/column
coordinates; column is optional. Source tags are explicit values. Automatic caller
location capture is a later tooling task.

`for_each(..., key_label=formatter)` optionally labels each rendered entry root.
The formatter receives the key and runs once when that entry is constructed,
untracked in its component scope. Payload updates and reorder retain the saved
label; a newly constructed entry formats its key again. Labels do not participate
in matching, and repeated keys still use occurrence order. Keys need only `Eq`;
no `Show` or `Debug` bounds are added.

Snapshots expose `node.debug_name`, `node.source`, `node.key_label` and
`node.components` as immutable values. Key labels always describe the keyed UI
entry root, independently of any component boundaries above it. Reading/observing
snapshots never invokes the formatter or application
getters. Node labels/source and key labels remain `None` unless explicitly set;
the component list is empty when no virtual boundaries were declared. No fallback
labels are formatted. Supplying `key_label` opts into formatting during
entry construction, even before an inspector is attached; omit it in a production
composition when labels are unnecessary. Saved snapshots retain these values
after removal/root disposal without retaining the component lifetime.

These are diagnostics of the displayed composition. A boundary added to a
function's result cannot identify the signals/effects created earlier in that
function; reactive ownership remains separate. Metadata is stored during
construction so a later inspector query can read it without rerunning setup.

### Specified and computed styles

`NodeSnapshot.specified_style` retains the local concrete declaration, including
unset fields and token references. `style_type` identifies its concrete type.
Use declaration.get() with an expected type to inspect its data. Its layout field
contains cached common root properties; component-specific values remain in the
original typed value.

`computed_style` describes a painter's resolved font, main text color,
background, radius and logical text alignment, plus container spacing. Its fields
are optional when inapplicable. Effective dimensions/content/padding/border come
from the existing snapshot geometry; host sizing can override specified dimensions.
There is no style inheritance beyond the framework's current actual behavior.

`stroke_color`/`stroke_width` describe the surface stroke, distinct from layout
border insets. `outline_color`/`outline_width`/`outline_offset` describe the separate
outline, including built-in focus feedback. `marker_color` is the checkbox/radio marker palette;
`placeholder_color` is the text input placeholder palette. These palettes remain
available even when their decoration is not shown. Checkbox/radio backgrounds
describe the indicator fill. The computed main text color remains distinct from
the placeholder color. This is resolved style data rather than a list of drawing
commands or a signal/state dump.

Values use the same immutable specs and color/stroke rules as built-in paint.
Focus and effective disabled state are saved with the owning root's painted
projection. Input disabling inherited from an ancestor is reported by
`node.disabled` and participates in the control painter's disabled appearance.
Reading styles never calls text/value/selection getters, custom painters,
measurement or layout and does not request a frame. No computed
style records are built during ordinary painting without a snapshot query/observer.

Custom paint callbacks have no inferred computed style. A custom painter can
provide an explicit pure resolver with `Painter.with_computed_style`. Explicit
declarations remain inspectable through the element's style contract.
Editable overrides and inspector UI remain subsequent extensions.

## Deferred UI actions

`UiRoot::post(callback)` queues work and returns a cancellation function.
Callbacks run FIFO after input processing and before the following layout/paint,
in one reactive batch. Work posted by a callback waits for the next action pass.
Posting during paint also waits; it does not reenter drawing. A task that changes
no UI state does not request a paint.

Cancellation skips an action that has not started. Root disposal cancels pending
actions and disconnects its wakeup notifier. Actions posted from a component
scope are also skipped if that scope is disposed before delivery. Callbacks run
untracked under their posting scope, or the root scope when posted outside a
component; subscriptions created by them share that lifetime.

`App(on_mount=...)` provides the mounted root before the first frame, under root
ownership. Use it to post initial work or attach completion listeners, registering
their disposal with `on_cleanup`.

The SDL host wakes its waiting event loop when work arrives. Native results can
arrive through SDL's main-thread event-watch bridge and then call `post`.
`post`, timers, present callbacks, signals and roots themselves are UI-thread APIs:
a foreign producer passes native data through the bridge rather than sharing
MoonBit objects.
Skerry's wakeup event contains only a registered SDL event type; it carries no
MoonBit references or payload pointers.

`UiRoot::post_delayed(delay_ms, callback)` schedules a one-shot action and returns
a cancellation function. A non-positive delay behaves like `post`. Due timers
run after queued posts in the same reactive batch, ordered by deadline and FIFO
for equal deadlines. A timer created during a callback waits for the next action
pass, even if it has become due. Future timers do not request a paint.

`UiRoot::after_present(callback)` requests a frame and returns a cancellation
function. The callback runs once after the next successful present, including a
cached-frame present, after the `Presented` observer notification. Registration
during paint can use that frame without requesting another paint. Callbacks run
in a batch under their posting scopes; changes request a subsequent frame.
Callbacks registered during present delivery wait for another present. Cancelling
the callback does not undo an already requested frame.

Both kinds of task follow the root and posting component lifetime. Disposed
scopes are pruned on the next scheduling pass; callbacks are never delivered
after disposal. Cancellation immediately releases the pending callback. The host
recalculates its wait after adding an earlier timer or cancelling a timer.

Custom hosts install `set_wakeup(notify)`, call `drain_actions()` after input and
before rendering, and call `record_present(paint_revision)` after a successful
present. Wait only when `needs_frame()` and `has_pending_actions()` are false;
`next_action_delay()` supplies the maximum wait in milliseconds, or `None` for
an indefinite wait. Zero means an action pass is due. The SDL host uses this
deadline with `SDL_WaitEventTimeout`; a timeout resumes the loop without
dispatching the previous event again. With no work or timers, it waits indefinitely.

The notifier only wakes the loop; it must not drain the queue. Attaching it after
actions or timers were posted immediately notifies the host. Root disposal also
notifies the host so a blocked loop can exit. Timer and frame notifications within
one reactive update share a wakeup, delivered after values materialize.
`mount(..., clock=...)` and
`App::mount(..., clock=...)` accept a monotonic millisecond clock for custom hosts
or deterministic tests. The default comes from MoonBit's monotonic clock.

## Text and layout

Text, button labels, checkbox labels and radio labels wrap by character at their
laid out content width. Button padding reduces the width available to its label
and contributes to the outer height. An automatic height follows the wrapped
content, including inside nested rows and columns and after resizing or reactive
text updates. Elements in a row with automatic height can stretch to the row's
height.
Checkbox and radio labels use the width remaining after their indicator and gap.

For text, controls, rows and columns, `BoxStyle.width` and `BoxStyle.height` describe the
outer frame. A row can shrink an element's width when space is limited; wrapping
uses the resulting width. An explicit height stays fixed, so content can extend
beyond a frame that is too short. The root frame uses the size passed to layout
or paint.

Text input keeps one line and scrolls its value horizontally.

Cursor movement and selection changes request paint and reuse layout and cached
text measurements. Repeated navigation at a boundary, repeated Select All, empty
edits and copying text request no frame when the visible state stays unchanged.
Replacing a selection with the same text only repaints the collapsed selection
and does not call `on_change`. Actual text changes invalidate layout because they
can change intrinsic sizing. Submit callbacks request work through their own state
changes; consuming Enter alone does not require redraw.

Mounted view reactivity owns these requests. Custom hosts connect
`View.mount_reactivity` to their paint/layout scheduling; input return values
report whether an event was handled, rather than imply layout invalidation.

`BoxStyle.grow(weight)` distributes positive free space among children of a row or
column. The default is zero. `BoxStyle.shrink(weight)` distributes a space deficit,
weighted by each child's preferred size; its default is one. `shrink(0.0)` keeps
an item from shrinking. Growth starts from the preferred size, so `grow(1.0)`
does not imply equal-sized children with different preferred sizes.

`min_width`, `max_width`, `min_height` and `max_height` constrain the outer frame
in logical UI units, including its padding. Bounds are unset by default.
Specify weights and bounds as finite non-negative values. A minimum takes precedence over a conflicting
maximum and can cause overflow. A bound can change an explicit width or height.
Bounds limit allocation; clipping remains controlled by `clip` or `scroll_view`.
The root frame always follows the host size passed to layout or paint.

Use `min_width(0.0)` to let a row child shrink below its automatic content minimum.
The corresponding main axis in a column is height. A growing ScrollView can fill
the remaining space; its content retains its natural scroll extent. The basic
example keeps its header and Run button fixed while its input and list adapt:

```mbt nocheck
///|
let input = @legacy.text_input(
  style=@legacy.TextInputStyle().surface(
    @style.BoxStyle().grow(1.0).min_width(0.0).max_width(600.0).height(44.0),
  ),
)

///|
let button = @controls.button("Run").style(@style.FlexStyle().width(120.0).height(44.0).shrink(0.0)).build()

///|
let toolbar = @elements.row(
  [input, button],
  style=@elements.FlexStyle().spacing(12.0),
)

///|
let list = @elements.scroll_view(
  content,
  style=@style.BoxStyle().grow(1.0).min_height(0.0),
)
```

`justify_content` and `align_items` position children of a `row` or `column`.
In a row, the main axis is horizontal and the cross axis is vertical; in a column
they are vertical and horizontal. `BoxStyle.align` controls text inside its frame.

- `justify_content`: `Start` (default), `Center`, `End`, `SpaceBetween`,
  `SpaceAround`, `SpaceEvenly`. Distribution uses space remaining after preferred
  sizes, grow/shrink, padding and fixed `spacing`.
- `align_items`: `Stretch` (default), `Start`, `Center`, `End`.
- `align_self`: `Auto` (default) inherits the parent's `align_items`; `Start`,
  `Center`, `End` and `Stretch` override it for one child.

Stretch fills automatic cross-axis sizes within min/max bounds. Controls and
containers with explicit cross-axis dimensions keep those dimensions. A box's
width/height supply its preferred size; use bounds or a non-stretch alignment
to constrain its cross-axis allocation.

```mbt nocheck
///|
let toolbar = @elements.row(
  [input, button],
  style=@elements.FlexStyle()
    .height(56.0)
    .spacing(12.0)
    .justify_content(SpaceBetween)
    .align_items(Center),
)

///|
let title = @elements.text("Skerry", style=@elements.TextStyle().align_self(Center))
```

The alignment enums are available from `@style`. Explicit
`Start`, `Stretch` and `Auto` overrides survive the corresponding style merge, while unspecified
properties preserve the original values. `ScrollView` keeps its content anchored
at the scroll origin. Set container alignment on rows/columns inside it and use
`align_self` to place the viewport in an enclosing row/column.

`BoxStyle.merge` preserves unspecified properties and treats zero as an explicit
override. Layout properties are retained in snapshot `specified_style`, with
the resolved allocation in `frame` and `content`.

## Scrolling and clipping

`scroll_view(child, axis=Vertical, offset=signal, style=...)` displays one child
inside a bounded viewport. Its size comes from the root host or parent layout,
or from `BoxStyle.width`/`BoxStyle.height`. The child keeps its natural extent on the
scroll axis. Padding belongs to the viewport and provides room for focus outlines.
Along an overflowing scroll axis, the content edge clips scrolling children and
keeps the end padding fixed. Along the other axis, and when content fits,
decorations can use the padding box. The reserved scrollbar gutter always clips
children. The default axis is vertical and the default offset is an internal signal.

```mbt nocheck
///|
let offset = @reactive.signal(0.0)

///|
let list = @elements.scroll_view(
  @elements.column(Array::makei(100, index => @elements.text("Row \{index}"))),
  offset~,
  style=@style.BoxStyle().height(240.0),
)
```

Positive offsets move content toward the start. Each mounted viewport clamps
the requested signal value to its own content extent. Painting and resizing
do not write the clamped value back to the signal; wheel input writes the new
effective offset. Scrolling requests paint and reuses the layout cache.

An overlay scrollbar appears on the right for vertical scrolling or at the
bottom for horizontal scrolling. It keeps the content width/height unchanged,
uses a proportional thumb with a minimum target size, and disappears when the
content fits. The default is a 12-unit theme-colored track with an 8-unit thumb
inset by 2 units. These logical dimensions follow the display scale.
Set `scrollbar_gutter=true` to reserve the styled track thickness in layout and
child clipping. This strip remains when content fits, so its cross-axis size
stays stable. A disabled scrollbar reserves no space. Select uses this mode.
The track stays at the right/bottom edge; content padding separates content from
it without pushing it inward. Padding along the scroll axis insets the track ends.
Use `ScrollbarStyle()` with methods to configure thickness, track/thumb
colors, separate corner radii and thumb inset:

```mbt nocheck
@elements.scroll_view(
  content,
  scrollbar_style=@style.ScrollbarStyle().thickness(24.0).track_color(@foundation.Color::rgb(r=235, g=235, b=235)).thumb_color(@foundation.Color::rgb(r=100, g=100, b=100)).thumb_radius(3.0).thumb_inset(3.0),
)
```

Set `scrollbar=false` to hide it. Dragging keeps the grab position
within the thumb and continues outside the viewport. Pressing the track pages
once by the viewport length; holding does not repeat. Scrollbar input preserves
keyboard focus and does not activate controls underneath. Capture follows node
identity through keyed reorder and ends on cancellation, removal or focus loss.
Hosts using `LayoutState` directly pass `HitTarget.scrollbar` to each
`pointer_*_path` call for the captured press, call `LayoutState::pointer_cancel`
on cancellation, and preserve focus/suppress activation for scrollbar targets.
`UiRoot` handles this routing automatically.

The SDL host supports fractional vertical and horizontal wheel input,
including flipped direction. It currently maps one wheel unit to 40 logical UI
units. Custom hosts call `UiRoot::scroll_at(size~, point~, delta~)` with root
coordinates and logical deltas; positive deltas scroll down/right. The deepest
eligible viewport consumes the event. At a boundary it bubbles to an enclosing
viewport; partial movement consumes the whole event. Disabled overlays block
wheel input as well as pointer input.

Tab and Shift+Tab reveal the newly focused control with minimal movement,
starting with its innermost scroll viewport. Padding and static clips are
respected; an oversized control keeps an already visible region. Manual
scrolling does not continually pull the viewport back to the focused control.

Controls handle keyboard events first. Unhandled, unmodified navigation keys
scroll the nearest eligible ancestor: arrows move 40 logical units on the matching
axis, PageUp/PageDown move one viewport length, and Home/End move to a boundary.
At a boundary the key can bubble to an enclosing viewport. With no focus, a
root `ScrollView` handles these keys. Text input retains its caret/selection
handling for Left/Right and Home/End.

`UiRoot::key_down(event, size=host_size)` accepts the current logical viewport size;
otherwise it uses the last paint or pointer/wheel input size. The SDL host
supplies the size for navigation keys. If Tab arrives before any host size is
known, reveal is deferred to preparation of the first paint, before drawing.

Its boolean result reports command consumption. Native hosts cancel that key's
generated text input when it is consumed; the SDL adapter tracks this per window,
including repeats of held keys. `UiRoot::text_input` delivers independent committed
strings unchanged, including spaces and IME text.

`view.translated(Point(...))` moves paint and input coordinates without changing
layout allocation, scroll extent or identity. Repeating it replaces that node's
translation. `view.clip()` clips the node and its descendants to its translated
outer frame. Paint and hit testing share ancestor clips and offsets, including
visible child overflow. Clips exclude their bottom and right edges. Captured
pointer move/release still reach their target outside a clip, while click
activation requires a visible hit on release.

Virtualized lists are a future extension.

## Select

`select` builds a single-value selector on top of `popup` from an
`ArrayView[SelectOption[T]]`. Each option describes a value of type `T`, its label
and whether it is disabled. The writable model is `Signal[T?]`; `None` displays the placeholder.
Without `selected`, the control owns an initially empty selection.

```mbt check
///|
test "select with a typed model" {
  let selected = @reactive.signal(Some("moonbit"))
  let rust_label = @reactive.signal("Rust")
  let go_disabled = @reactive.signal(true)
  let control = @legacy.select(
    [
      @legacy.SelectOption("moonbit", label="MoonBit"),
      @legacy.SelectOption("rust", label=rust_label),
      @legacy.SelectOption("go", label="Go", disabled=go_disabled),
    ],
    selected~,
    placeholder="Choose a language",
    style=@legacy.SelectStyle()
      .surface(@style.BoxStyle().width(220.0))
      .list(@style.BoxStyle().max_height(180.0)),
    on_change=fn(event) {
      if event.value == Some("rust") {
        event.prevent_default()
      }
    },
  )
  ignore(control)
}
```

Click, Enter, Space or Up/Down opens the list at the selected enabled option
(otherwise the first enabled one; Up starts at the last when selection is empty).
Up/Down wraps through enabled options. Home/End goes to the first/last enabled
option. Navigation moves focus and reveals that option without writing the model.
Enter, Space or a click confirms it. A prevented change keeps the list open;
confirming the current value simply closes it without another change event.
Escape or an outside press dismisses without committing. Tab stays within the
open popup. Closing restores focus to the field.

Text input searches enabled labels by a case-insensitive prefix. A pause longer
than 700 ms starts a new prefix; repeating a letter cycles matching options.
Searching schedules no timer or idle work. Options are copied once. Each label
accepts String, Signal[String], Computed[String] or Binding[String]; disabled
accepts the corresponding Bool sources and defaults to false. Construction reads
neither source. Option labels and availability are subscribed while the list is
open; the selected field label is also subscribed while closed. Input, painting
and snapshots read applied values. Descriptions can be reused in several Select
instances; each instance owns its nodes and subscriptions. Values require Eq and
do not need to implement Show.
Empty options disable the field. A model value absent from the options displays
the placeholder and is preserved until a user confirms another value.

The floating list matches the field width, flips at window edges and contains a
scroll viewport with a stable gutter so options do not lie beneath the scrollbar.
Its default padding is four logical pixels on each side and stays in place while
scrolling. Override it through `SelectStyle.list(BoxStyle().padding(...))`;
explicit zero padding is preserved. For larger corner radii or borders, supply
matching padding in that list style.
Keyboard focus uses background feedback, like pointer hover, without a default
option outline. Selection keeps its distinct background and check. Explicit
`option`/`selected` state appearances can still supply their own colors or stroke.
The arrow and check are vector strokes, independent of font glyph coverage.
Custom renderers implement `SceneRenderer::draw_line(start, end, color, width)`
in logical coordinates; the Skia renderer scales and antialiases these strokes.
`SelectStyle` has `surface`, `label`, `placeholder`, `list`,
`option` and `selected` parts. `option` and `selected` accept `ListItemStyle` for
their surface/text declarations; `selected` layers over `option` for the committed
value, also marked with a check, while focus marks the active navigation target.
Global SelectStyle rules,
theme tokens and reactive styles work through the same style projections as
custom components. `placement` accepts the same positions as `popup`.

## Menus

`menu` anchors a command menu to an existing view. It owns its open state by
default. An optional `open` signal exposes that state, and `on_change` can
prevent opening or closing. Item labels and availability accept reactive sources.

```mbt check
///|
test {
  let changed = @reactive.signal(false)
  let view = @legacy.menu(@controls.button("Actions"), [
    @legacy.MenuItem(
      "Save",
      on_select=fn() { changed.set(false) },
      disabled=@reactive.bind(fn() { !changed.get() }),
    ),
    @legacy.MenuItem::separator(),
    @legacy.MenuItem::submenu("Export", [
      @legacy.MenuItem("Text file", on_select=fn() { () }),
      @legacy.MenuItem("Image", on_select=fn() { () }),
    ]),
  ])
  ignore(view)
}
```

Click, Enter or Space toggle the menu. Down and Up open at its first and last
enabled item. Arrows and Home/End navigate, and typing searches labels. Hover or
Right opens a submenu. Left and Escape return to its parent. Activating a command
closes the menu chain and restores focus to the anchor. Outside presses dismiss
the chain and consume the press. Closing releases the session's subscriptions.
Opening with the mouse leaves items unhighlighted until hover or keyboard
navigation. Hovered submenus remain open while the pointer is in their anchor
or content and close when it leaves that branch, including the host window.
Short menus reserve no scrollbar strip; long menus scroll with the track over
the trailing padding, clear of labels and submenu indicators.

`MenuStyle().surface(...).item(...).separator(...)` customizes the floating
surface, command rows and separators. Its parts support theme rules and reactive
style sources, including `select`, like the other component styles. Submenus
share the menu style and use the popup placement rules at viewport edges.

## Popups

`popup` attaches floating content to an anchor while keeping its logical parent,
context, theme and disabled state. It occupies only the anchor's space in normal
layout. The surface paints above ordinary content, including later siblings,
and escapes ancestor clips and scroll viewports. Paint, hit testing and snapshots
share the same logical window coordinates.

```mbt nocheck
///|
fn actions() -> @view.View {
  @view.popup(@controls.button("Actions").build(), placement=BottomEnd) <| fn(close) {
    @elements.column(
      style=@elements.FlexStyle()
        .width(200.0)
        .spacing(8.0)
        .padding(@foundation.Insets::all(12.0))
        .background(@style.surface_token)
        .stroke(@style.border_token)
        .radius(8.0),
    ) <| [
      @controls.button("Close").on_click(close).build(),
    ]
  }
}
```

The popup owns its initially closed state by default. Click, Enter and Space
toggle its anchor, preserving the anchor's existing handlers. An optional
`open=signal` exposes that same state to its owner. `trigger=Manual` leaves the
anchor's behavior intact for opening controlled by the application; use it with
an external signal. Trigger behavior and placement are independent.

The content builder runs once per open session. Closing disposes its subscriptions
and local state; reopening builds fresh content. Keep persistent application data
in an external model. Equal open values and paint-only updates retain the current
instances and layout cache. Its `close` function follows the popup's change policy
and becomes inactive when that session is disposed, so a retained callback cannot
close a later session.

Placement defaults to `BottomStart`, with a gap of 4 logical units. `BottomEnd`,
`TopStart`, `TopEnd`, `LeftStart` and `RightStart` are also available. Placement
flips to the opposite side when that side has more space, then clamps to the
window. Natural content size is bounded by the viewport; use `scroll_view` within
the content when a large surface needs scrolling. Popup content does not increase
the anchor's scroll extent, and focus reveal or wheel input inside it does not
scroll the anchor's outer containers.

An outside press closes the topmost popup and consumes the press, so its release
cannot activate the content underneath. The anchor is excluded from outside
dismissal; its Click trigger toggles the popup. Escape first reaches the focused control;
if unhandled, it closes the topmost popup, including when nothing is focused.
The optional `on_change` receives `ChangeEvent(true)` before opening and
`ChangeEvent(false)` before closing and may prevent either change. Outside
dismissal and the content's `close` function use this same policy. Programmatic
writes to `open` remain ordinary model updates.

By default, opening focuses the first available Tab stop. Tab and Shift+Tab cycle
within the topmost popup that owns focus. Closing restores previous live focus or
the anchor; closing a nested popup returns focus to its parent. `focus=false`
preserves initial keyboard focus and does not contain Tab navigation, for passive
surfaces. Disabled anchors or ancestors suspend popup painting and input while retaining its
model and content; re-enabling makes it available again.

Layers follow logical tree order: later popup surfaces appear above earlier ones,
and nested surfaces appear above their parents. Snapshots retain the logical tree;
the floating `Popup` node's `overlay` records its trigger ID and input policies.
Geometry and theme are frozen with the completed paint, as for ordinary nodes.

Custom hosts can use `View::overlay_targets`, `View::overlay_tab_paths` and
`LayoutState::overlay_contains` to implement the same dismissal and focus policy.
`UiRoot` wires this automatically.

## Dialogs

`dialog` opens a centered modal surface with a full-window backdrop. The anchor
opens it by click, Enter or Space; visibility is owned internally by default.
An optional `open` signal and `trigger=Manual` support application-controlled
opening, following the same conventions as `popup`.

```mbt check
///|
test "dialog with internal state" {
  let control = @legacy.dialog(@controls.button("Open")) <| fn(close) {
    @elements.column(style=@elements.FlexStyle().spacing(16.0)) <| [
      @elements.text("Save changes?"),
      @controls.button("Close").on_click(close).build(),
    ]
  }
  ignore(control)
}
```

Content is constructed once per opening and disposed when closed. Keep persistent
data outside the builder; a retained `close` cannot affect a later session.
Escape, backdrop presses and the supplied `close` request `on_change(false)`;
`event.prevent_default()` cancels the transition. `close_on_escape=false` and
`close_on_backdrop=false` disable those dismissal routes while keeping an explicit
close button usable. Direct writes to `open` remain ordinary model updates.

The first available control receives focus. Tab and Shift+Tab cycle inside the
dialog, and closing restores the previous live focus or its anchor. The backdrop
blocks background presses and scrolling, including when closing is prevented.
Dialogs without focusable content also block background keyboard/text input.
Programmatic focus requests cannot move focus outside the active modal. Select
and other popups inside a dialog paint above it; Escape dismisses the top layer
first, restoring focus within its parent.

The default surface is 420 logical pixels wide, with 24 pixels of padding and a
24-pixel gap from window edges. Width and height are bounded by the available
viewport; tall content scrolls within the surface. `DialogStyle.surface` controls
the panel; `DialogStyle.backdrop` controls its background and window-edge padding.
Both support theme rules, tokens and reactive declarations through the existing
style system. The surface follows the current light/dark theme automatically.

```mbt check
///|
test "dialog style and dismissal policy" {
  let open = @reactive.signal(false)
  let control = @legacy.dialog(
    @controls.button("Open").build(),
    open~,
    close_on_backdrop=false,
    style=@legacy.DialogStyle()
      .surface(@style.BoxStyle().width(500.0).radius(16.0))
      .backdrop(@style.BoxStyle().padding(@foundation.Insets::all(16.0))),
    fn(close) { @controls.button("Close").on_click(close).build() },
  )
  ignore(control)
}
```

Snapshots retain the logical hierarchy. `NodeSnapshot.overlay` contains an
`OverlaySnapshot` with `trigger_id` and a value-only `OverlayBehavior`.
`OverlayTarget` carries the same policies; its `trigger_id` is the fallback
target for focus restoration. Component names describe identity for diagnostics;
the host routes input through independent policies:

| Field | Values | Meaning |
| --- | --- | --- |
| `focus` | `Preserve`, `Cycle`, `Contain` | Leave focus alone; enter/cycle/restore it; additionally restrict it to the layer. |
| `pointer` | `PassThrough`, `BlockOutside` | Permit outside pointer/wheel input or block it and place the layer above background layers. |
| `escape`, `outside_press` | `Ignore`, `Consume`, `Dismiss` | Forward the event, consume it without closing, or request closing and consume it. |

These capabilities combine independently. A layer can block pointer input while
preserving keyboard focus, or contain focus while permitting background clicks.
Ignored events continue to lower eligible layers. Keyboard routing stays within
the active containing focus scope; pointer routing stops at a blocking boundary.
`Dismiss` consumes the event even when `on_change` prevents closing.
Custom hosts use `View::focus_allows_path` for focus requests and
`View::pointer_allows_path` for activation/capture, along with the shared overlay
protocol. A popup uses `Cycle` (or `Preserve` for `focus=false`), `PassThrough`, and
`Dismiss` for both closing routes. A dialog uses `Contain` and `BlockOutside`;
disabled closing routes use `Consume`.
`UiRoot` handles this automatically. The lower-level `@view.modal` primitive is
available for compound controls that supply their own content and backdrop.
Its `style` accepts `FlexStyle` and arranges content as a column inside the
viewport-sized layer. Set `align_items` and `justify_content` to choose placement;
`dialog` explicitly sets both to `Center`. Background and window-edge padding
belong to the same style's surface. Modal input and dismissal policies apply
independently of content placement.

## Disabled controls and wrappers

Controls and containers accept the same named `disabled` property:

```mbt nocheck
///|
let blocked = @reactive.signal(false)

///|
let permanently_disabled = @controls.button("Unavailable").disabled(true).build()

///|
let direct = @controls.button("Save").disabled(blocked).build()

///|
let derived = @controls.button("Save").on_click(submit).disabled(@reactive.bind(fn() { !model.valid() })).build()

///|
let section = @elements.column(children, disabled=blocked)
```

The property accepts a Bool, a Signal[Bool], a Computed[Bool], or a Binding[Bool]
through the readonly BoolValue source protocol. Constant values need no
subscriptions.
A Binding describes a pure producer; construction neither evaluates it nor
creates an effect. Each mount owns its subscription and resolved value.
Capture model handles when building content. Binding restores its construction
context within the same root; a foreign root supplies its own mount context.

Reactive sources materialize on mount and after dependency changes. Paint,
input and snapshots read concrete values and never evaluate the disabled
producer. Equal results remain idle; changes request paint while retaining
layout and text caches. In a batch the final values materialize before
availability callbacks and invalidation observers run.

Disabled applies to the view and its entire subtree: pointer/direct activation,
keyboard/text input, clipboard, focus traversal, wheel and scrollbar input.
Children cannot override a disabled ancestor with disabled=false. An interactive
wrapper preserves its child's local property when disabled is omitted; an
explicit disabled argument replaces that same node's local source, preserving
identity. BoxStyle.disabled(Appearance) configures the visual state separately.

Disabled views keep their layout and paint. Inside their frame they block
pointer targeting of siblings behind them and enclosing click handlers.
Later stack children are in front; an enabled control in front can receive input.
Disabling ends active pointer/scrollbar capture, keyboard press and focused
sessions. Re-enabling retains values and caret/selection but does not restore
focus or resume a cancelled press. Branch/root disposal stops subscriptions.
Snapshots retain the effective disabled value of the completed paint.

UiRoot manages all binding and input lifecycle work. Low-level custom hosts
must mount_reactivity before painting or dispatching reactive properties, and
use on_disabled_change to revalidate focus/capture, including descendants.
The callback runs after source values materialize; invalidate before invoking
application callbacks. Bare View operations do not select a particular root;
use UiRoot input methods for the mounted instance and its owning providers.

For `interactive(button(...))`, pointer release, `click_at`, Enter and Space
activate the button and each wrapper's `on_click` once, from inside out. The same
rule applies to checkbox and radio activation. Key observers are preserved.
Enter handled by a text input's `on_submit` submits the value without
activating wrapper click handlers.

## Input lifecycle

The SDL host automatically follows the operating system's display scale.
App width/height, styles, font sizes, pointer positions, scroll offsets and snapshot
geometry use logical UI units. At 150%, a 100-unit control occupies 150 physical
pixels. No application signals or style multipliers are needed.

Windows are created with high pixel density enabled. Initial App dimensions are
converted to the platform's window coordinates; later resize and display-scale
changes preserve the mounted UI, focus, control values and subscriptions. Skia
draws text, images, strokes and clips at the physical pixel scale on the selected
CPU or GPU surface. A scale change also invalidates a cached frame when
the pixel extent stays unchanged. An unchanged logical viewport reuses layout and
text measurements. Window mouse coordinates are converted to the same logical
space for hit testing, selection, dragging and wheel input.

Custom hosts pass logical viewport sizes and input coordinates to UiRoot. Custom
raster renderers read `RasterTarget.scale` and paint at `target.logical_size()`.
`viewport` is the full physical output size; `x`/`y` are the locked region's physical
origin. Translate the canvas by `(-x, -y)` before applying the logical scale.
Width/height/row_bytes describe the locked physical pixel storage, rather than
the whole viewport. With a full buffer, origin defaults to zero and viewport to
the buffer size; scale defaults to 1.0. Use the same viewport snapshot for surface
resize, scene recording and the raster target, even if the window changes during
painting. Source
image rectangles remain image pixels and destination rectangles use logical units.

Use `UiRoot::click_at` for direct activation. Native pointer input uses
`pointer_down`, `pointer_move`, and `pointer_up`: release activates a control only
after a press captured that same live control. A release without a press is
ignored. Direct activation does not produce pointer down/up callbacks.

`View.on_hover(callback)` and `ElementEvents(on_hover=...)` observe entry and
exit of the entire logical subtree, including popup descendants. Moving between
children keeps the parent's hover active. These callbacks do not make a view
focusable or create a wrapper. Custom low-level hosts obtain observers from
`View::hover_targets`, deliver exits from inner to outer and entries from outer
to inner, and recheck node identity after callbacks that may detach content.
`UiRoot` handles this dispatch automatically.

`pointer_cancel` ends capture without release or activation and calls
`on_pointer_cancel`. Button, checkbox, radio, text input, and interactive wrappers
accept this optional callback. Text input stops dragging and retains its selection.
`focus_lost` cancels capture and blurs the focused control; custom hosts should call
it when their window loses input focus. The SDL host handles this automatically.

Removing a focused or captured control runs blur/cancel before detachment.
Reordering a retained keyed control preserves focus and capture. `dispose` cancels
input and releases subscriptions once; subsequent input on that root is ignored.

## API stability

Import the packages used by each part of the application. Public APIs and
package paths may change during the `0.x` releases.

## Current scope

This is a native desktop preview with a single-window SDL host, Skia CPU/OpenGL
rendering and Windows D3D12 rendering. Renderer factories can be composed with
platform-specific candidates and an initialization fallback to CPU. Built-in
controls include text and choice inputs, Select, command menus with submenus,
and modal dialogs.

Web targets, multiple native windows, accessibility integration, IME composition,
grapheme-aware editing/complex text shaping, an animation system, virtualized
lists and SVG are not implemented. Text input accepts committed text but does
not render an IME preedit session. Font selection is limited to the platform
default typeface and configurable size. Metal, Vulkan and ANGLE/D3D11 integrations
are future work. Rendering is event-driven and native Skia renderers reconstruct
damaged pixels, reuse recorded commands for unaffected elements and cache the
shared paint/input geometry. Painter-only recording skips unchanged subtrees;
shared command blocks are also reused during damage comparison.
