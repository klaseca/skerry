# Skerry

Skerry is an experimental native desktop UI framework for MoonBit, built around
declarative composition and fine-grained reactive updates. The default host
uses SDL 3 for windows and input, with Skia as the renderer. CPU rendering is the
default; OpenGL and Windows D3D12 renderers are available explicitly. Renderer
selection can try platform-specific candidates with a CPU fallback.

## Getting started

Clone the repository:

```sh
git clone https://github.com/klaseca/skerry.git
cd skerry
```

Use the MoonBit compiler version recorded in [`.moonbit-version`](.moonbit-version)
and install Node.js for the SDL and Skia build hooks. Windows builds require
an MSVC-compatible native toolchain.

### Prepare the native libraries

Run [`setup.mbtx`](setup.mbtx) once from the Skerry workspace root. It prepares
the pinned SDL and Skia installations for ordinary Moon commands.

```sh
moonx setup.mbtx
moon run examples/basic
```

> **Warning:** `moon clean` removes both native SDKs and their caches under
> `_build/.artifacts`. Run `moonx setup.mbtx` again from the workspace root
> to restore SDL and rebuild Skia from source.

For source build prerequisites, see the [SDL setup instructions](https://github.com/klaseca/sdl-mbt#using-the-installed-library)
and [Skia build guide](https://github.com/klaseca/skia-mbt/blob/main/docs/building-skia.md).

### Use installed native libraries

- Install the SDL 3 development headers and libraries. Set `SDL3_INSTALL_PATH` to
  their absolute installation path if SDL is not discovered automatically.
- Set `SKIA_PATH` to an absolute dependency root containing `include/c/sk_types.h`
  and `out/<system>/<architecture>/release/libSkiaSharp.*`.

See the [SDL installation instructions](https://github.com/klaseca/sdl-mbt#using-the-installed-library)
and [Skia installation instructions](https://github.com/klaseca/skia-mbt#installation).
MoonBit downloads the published bindings when resolving workspace dependencies.

On Windows x64, configure the paths in a PowerShell session with the native
compiler available. Adjust these example paths to your installations:

```powershell
$env:SDL3_INSTALL_PATH = "C:\Libraries\SDL3"
$env:SKIA_PATH = "C:\Libraries\skia"
$env:PATH = "$env:SDL3_INSTALL_PATH\lib\x64;$env:SKIA_PATH\out\windows\x64\release;$env:PATH"
```

The directories added to `PATH` must contain `SDL3.dll` and `libSkiaSharp.dll`.
GPU rendering requires the corresponding API enabled in the native Skia build.
See [renderer configuration](modules/skerry/README.mbt.md#rendering) for requirements
and fallback selection.

Run the basic example from the repository root:

```sh
moon run examples/basic
```

Skerry targets native builds. Windows checks covered CPU rendering, OpenGL and
D3D12. Debian checks covered CPU rendering, OpenGL on X11 and Wayland,
and CPU fallback when OpenGL initialization fails.
The Linux OpenGL checks used virtual or software graphics. macOS verification
is pending.

## Examples

Runnable applications are available in the [examples directory](examples).
From the repository root, use `moon run` followed by the example directory path.

## Development

With the native dependencies configured, run:

```sh
moon fmt --check
moon check --deny-warn
moon test --deny-warn
moon build --deny-warn
```

### Button benchmarks

Run the native release benchmarks on the same machine before and after a change.
Compare several runs with the same toolchain and Skia build.

```sh
moon bench --release --target native --deny-warn modules/skerry/src/render/skia/button_bench_wbtest.mbt
```

The suffix gives the number of items in a column. Each row has 48 logical
pixels of available height. Scene recording excludes rasterization.

| Case | Work per iteration |
| --- | --- |
| `build` | Build one styled button without mounting it |
| `first` | Build and mount a column of buttons, record the first scene and dispose the root |
| `text`, `row`, `headless` | Same lifecycle for 100 text elements, rows with text or headless buttons with text |
| `hover-pair` | Enter and leave the first button, record both scenes and compute both damage regions |
| `label` | Change the first label between two strings and record one scene |
| `resize` | Alternate the viewport width between 160 and 200 logical pixels and record one scene |
| `raster` | Fully repaint the mounted tree into a reusable Skia CPU buffer at scale 1 |

The update cases reuse the mounted tree. Compare `label` across column sizes
to see how much an edit to one child costs as the number of siblings grows.
The benchmark checks that hover changes the scene without triggering layout
and that changing the label triggers layout. No case includes window presentation.

## Documentation

See the [API guide](modules/skerry/README.mbt.md) for application development and
framework extension points.

The project is under active development, and its API may change between releases.
