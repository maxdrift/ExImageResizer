# ExImageResizer

A high-performance Elixir library for image resizing powered by Rust NIFs. Built on top of the `image` crate for fast, memory-efficient image processing.

## Features

- **Multiple resize types**: fit, fill, exact, and thumbnail
- **Fast image resizing** with Lanczos3 filtering
- **Multiple format support**: JPEG, PNG, GIF, BMP, WebP
- **Thumbnail generation** with optimized algorithms
- **Image dimension detection**
- **Memory efficient** binary data handling
- **Rust-powered** for maximum performance

## Installation

Add `ex_image_resizer` to your list of dependencies in `mix.exs`:

```elixir
def deps do
  [
    {:ex_image_resizer, "~> 0.1.0"}
  ]
end
```

## Usage

### Resize Types

ExImageResizer supports four resize types:

- **`fit`** - Resize to fit within dimensions (maintains aspect ratio)
- **`fill`** - Resize to fill dimensions exactly (maintains aspect ratio, crops excess)
- **`exact`** - Resize to exact dimensions (ignores aspect ratio)
- **`thumbnail`** - Create thumbnail (fast, maintains aspect ratio)

### Basic Image Resizing

```elixir
{:ok, image_data} = File.read("input.jpg")

# Resize from binary data (defaults to fit)
{:ok, resized} = ExImageResizer.resize(image_data, 800, 600, "jpg")

# Resize with specific type using convenience functions
{:ok, fit_resized} = ExImageResizer.resize_fit(image_data, 800, 600, "jpg")
{:ok, fill_resized} = ExImageResizer.resize_fill(image_data, 800, 600, "jpg")
{:ok, exact_resized} = ExImageResizer.resize_exact(image_data, 800, 600, "jpg")
{:ok, thumbnail} = ExImageResizer.resize_thumbnail(image_data, 200, 200, "jpg")

# Resize with specific type using core function
{:ok, resized} = ExImageResizer.resize_image_with_type(image_data, 800, 600, "jpg", "fill")
```

### File Operations

```elixir
# Resize file directly (defaults to fit)
ExImageResizer.resize_file!("input.jpg", "output.jpg", 800, 600)

# File operations with specific resize types
ExImageResizer.resize_file_fit("input.jpg", "output_fit.jpg", 800, 600)
ExImageResizer.resize_file_fill("input.jpg", "output_fill.jpg", 800, 600)
ExImageResizer.resize_file_exact("input.jpg", "output_exact.jpg", 800, 600)
ExImageResizer.resize_file_thumbnail("input.jpg", "output_thumb.jpg", 200, 200)

# Using core function with type
ExImageResizer.resize_file_with_type("input.jpg", "output.jpg", 800, 600, "fill")
```

### Thumbnail Generation

```elixir
{:ok, image_data} = File.read("photo.jpg")

# Create square thumbnail (convenience function)
{:ok, thumbnail} = ExImageResizer.thumbnail(image_data, 150)

# Create thumbnail with specific dimensions
{:ok, thumbnail} = ExImageResizer.resize_thumbnail(image_data, 200, 200, "jpg")
```

### Image Information

```elixir
{:ok, image_data} = File.read("image.png")

# Get dimensions as tuple
{:ok, width, height} = ExImageResizer.get_dimensions(image_data)

# Get structured image info
{:ok, info} = ExImageResizer.info(image_data)
# => {:ok, %{width: 1920, height: 1080}}
```

### Supported Formats

- **Input/Output**: JPEG, PNG, GIF, BMP, WebP

## API Reference

### Core Functions

- `resize_image/4` - Resize image from binary data (defaults to :fit)
- `resize_image_with_type/5` - Resize image with specified resize type
- `resize_file/4` - Resize image file directly (defaults to :fit)
- `resize_file_with_type/5` - Resize image file with specified resize type
- `create_thumbnail/2` - Create thumbnail from binary data
- `get_dimensions/1` - Get image dimensions

### Resize Type Functions

- `resize_fit/4` - Resize to fit within dimensions
- `resize_fill/4` - Resize to fill dimensions exactly
- `resize_exact/4` - Resize to exact dimensions
- `resize_thumbnail/4` - Create thumbnail
- `resize_file_fit/4` - Resize file to fit within dimensions
- `resize_file_fill/4` - Resize file to fill dimensions exactly
- `resize_file_exact/4` - Resize file to exact dimensions
- `resize_file_thumbnail/4` - Create thumbnail file

### Convenience Functions

- `resize/4` - Resize with automatic error handling
- `resize_file!/4` - Resize file with exception on error
- `thumbnail/2` - Create thumbnail with error handling
- `info/1` - Get structured image information

## Performance

This library uses Rust NIFs for maximum performance:

- **Lanczos3 filtering** for high-quality resizing
- **Memory efficient** binary handling
- **Optimized thumbnail generation**
- **Fast format detection**

## Requirements

- Elixir 1.18+
- **Rust** is required only when building the NIF from source (see below). Consumers that use published precompiled NIFs do not need Rust.

## Precompiled NIFs (`rustler_precompiled`)

This library ships via [rustler_precompiled](https://hexdocs.pm/rustler_precompiled): CI builds native binaries per OS/arch and attaches them to a GitHub Release. Dependents download the matching `.tar.gz` at compile time (no Rust on their build host).

1. Tag the repo (e.g. `v0.2.0`). The workflow [`.github/workflows/release.yml`](.github/workflows/release.yml) builds five targets (`aarch64-apple-darwin`, `x86_64-apple-darwin`, `x86_64-pc-windows-msvc`, `x86_64-unknown-linux-gnu`, `aarch64-unknown-linux-gnu`) for NIF ABI **2.17** and uploads the tarballs to that release.
   - The native crate **must** declare NIF ABI features on `rustler` (`default-features = false` plus `nif_version_2_*` in `[features]`). See [rustler_precompiled: Using different NIF versions](https://github.com/philss/rustler_precompiled/blob/main/TROUBLESHOOTING.md#using-different-nif-versions). Without this, `philss/rustler-precompiled-action` fails with “Missing setup of NIF features” / `nif_version_2_17` errors, and follow-up `tar` steps fail because no artifact was produced.
2. After the workflow finishes, from this project root run:

   ```bash
   mix rustler_precompiled.download ExImageResizer --all --print
   ```

   Commit the generated `checksum-Elixir.ExImageResizer.exs` file to the repository.
3. In dependent apps, remove `config :rustler_precompiled, :force_build, ex_image_resizer: true` (and optional `{:rustler, ...}`) once you rely on precompiled artifacts.

Until the checksum file lists all targets, dependents should keep `config :rustler_precompiled, :force_build, ex_image_resizer: true` and an optional `{:rustler, "~> 0.37", optional: true}` dependency so Mix can compile the crate locally.

### EXIF

`ExImageResizer.exif/1` returns a map of EXIF fields (string keys from tag names) and a `:gps` map when GPS tags are present (including `latitude` / `longitude` in decimal degrees when parseable).

## Releases

### Creating a Release

This project uses Rust NIFs, which means releases must be built for the target platform. The NIFs are platform-specific and cannot be cross-compiled easily.

#### Building a Release

1. **On the target platform** (or a compatible one), ensure you have:
   - Elixir 1.18+ and Erlang/OTP installed
   - Rust toolchain installed (`rustc`, `cargo`)
   - All project dependencies

2. **Create the release**:

**Using Makefile (recommended):**
```bash
# Development release
make release

# Production release
make release-prod
```

**Using mix directly:**
```bash
# Install dependencies
mix deps.get

# Compile the project (this will compile Rust NIFs)
mix compile

# Create a release
mix release
```

The release will be created in `_build/dev/rel/ex_image_resizer/` (or `_build/prod/rel/ex_image_resizer/` if using `MIX_ENV=prod`).

#### Production Release

For a production release with optimizations:

**Using Makefile:**
```bash
make release-prod
```

**Using mix directly:**
```bash
MIX_ENV=prod mix deps.get --only prod
MIX_ENV=prod mix compile
MIX_ENV=prod mix release
```

#### Running the Release on Another Computer (No Elixir Required!)

The release includes the Erlang runtime (ERTS), so **you don't need Elixir installed** on the target machine.

1. **Copy the entire release directory** to the target computer:
   ```bash
   # The release directory contains everything needed
   _build/prod/rel/ex_image_resizer/
   ```

2. **On the target computer**, you only need:
   - The release directory (no Elixir, no Rust, no dependencies needed!)
   - Compatible OS/architecture (same as build platform)

3. **Run the CLI directly** (no Elixir installation required!):

   **On Unix (macOS/Linux):**
   ```bash
   # Navigate to the release directory
   cd ex_image_resizer

   # Use the custom commands (automatically available):
   ./bin/ex_image_resizer resize input.jpg output.jpg --width 800 --height 600
   ./bin/ex_image_resizer info input.jpg
   ./bin/ex_image_resizer thumbnail input.jpg thumb.jpg --size 150
   ```

   **On Windows:**
   ```cmd
   REM Navigate to the release directory
   cd ex_image_resizer

   REM Use the custom commands (automatically available):
   REM The release includes a .bat file for Windows execution
   bin\ex_image_resizer.bat resize input.jpg output.jpg --width 800 --height 600
   bin\ex_image_resizer.bat info input.jpg
   bin\ex_image_resizer.bat thumbnail input.jpg thumb.jpg --size 150
   ```

4. **Optional: Add to PATH** for system-wide access:

   **On Unix:**
   ```bash
   # Create a symlink to the release binary
   sudo ln -s $(pwd)/bin/ex_image_resizer /usr/local/bin/ex_image_resizer

   # Now you can use it from anywhere:
   ex_image_resizer resize input.jpg output.jpg --width 800 --height 600
   ```

   **On Windows:**
   ```cmd
   REM Add the bin directory to your PATH environment variable, or create a shortcut
   REM Then you can use it from anywhere:
   ex_image_resizer resize input.jpg output.jpg --width 800 --height 600
   ```

#### Platform-Specific Notes

- **macOS**: Builds are architecture-specific (Intel vs Apple Silicon). Build on the target architecture.
- **Linux**: Builds are generally distribution-agnostic, but glibc version matters. Build on a compatible Linux system.
- **Windows**: Requires MSVC toolchain. Build on Windows.

#### Using Docker for Cross-Platform Releases

If you need to build for a different platform, use Docker:

```bash
# Example: Build Linux release on macOS
docker run --rm -v $(pwd):/app -w /app elixir:1.18-alpine sh -c "apk add rust cargo && mix deps.get && MIX_ENV=prod mix release"
```

#### Release Contents

The release includes:
- Compiled Elixir BEAM files
- Compiled Rust NIFs (`.so` on Linux/macOS, `.dll` on Windows)
- All dependencies
- Erlang runtime (if using `:include_erts: true`)

#### Creating a Standalone Executable

To create a more portable release, you can configure `mix.exs` to include the Erlang runtime:

```elixir
def project do
  [
    # ... existing config ...
    releases: [
      ex_image_resizer: [
        include_erts: true,
        include_executables_for: [:unix, :windows]  # Generates both Unix and Windows executables
      ]
    ]
  ]
end
```

This makes the release completely self-contained and runnable without Erlang/Elixir installed on the target system.

## CLI Usage

The release includes a command-line interface for easy image resizing from the terminal.

### Basic Commands

```bash
# Resize an image
./bin/ex_image_resizer resize input.jpg output.jpg --width 800 --height 600

# Show image information
./bin/ex_image_resizer info input.jpg

# Create a thumbnail
./bin/ex_image_resizer thumbnail input.jpg thumb.jpg --size 150
```

### Resize Options

**On Unix:**
```bash
# Resize with different resize types
./bin/ex_image_resizer resize input.jpg output.jpg --width 800 --height 600 --type fit
./bin/ex_image_resizer resize input.jpg output.jpg --width 800 --height 600 --type fill
./bin/ex_image_resizer resize input.jpg output.jpg --width 800 --height 600 --type exact

# Specify output format
./bin/ex_image_resizer resize input.jpg output.png --width 800 --height 600 --format png
```

**On Windows:**
```cmd
REM Resize with different resize types
bin\ex_image_resizer.bat resize input.jpg output.jpg --width 800 --height 600 --type fit
bin\ex_image_resizer.bat resize input.jpg output.jpg --width 800 --height 600 --type fill
bin\ex_image_resizer.bat resize input.jpg output.jpg --width 800 --height 600 --type exact

REM Specify output format
bin\ex_image_resizer.bat resize input.jpg output.png --width 800 --height 600 --format png
```

**On Windows:**
```cmd
REM Resize with different resize types
bin\ex_image_resizer.bat resize input.jpg output.jpg --width 800 --height 600 --type fit
bin\ex_image_resizer.bat resize input.jpg output.jpg --width 800 --height 600 --type fill
bin\ex_image_resizer.bat resize input.jpg output.jpg --width 800 --height 600 --type exact

REM Specify output format
bin\ex_image_resizer.bat resize input.jpg output.png --width 800 --height 600 --format png
```

### Command Reference

**Resize Command:**
```bash
ex_image_resizer resize <input> <output> --width <w> --height <h> [options]
```

Options:
- `--width, -w <n>` - Target width in pixels (required)
- `--height, -h <n>` - Target height in pixels (required)
- `--type, -t <type>` - Resize type: fit, fill, exact, thumbnail (default: fit)
- `--format, -f <fmt>` - Output format: jpg, png, gif, bmp, webp (default: auto-detect)

**Info Command:**
```bash
ex_image_resizer info <input>
```

**Thumbnail Command:**
```bash
ex_image_resizer thumbnail <input> <output> [--size <s>]
```

Options:
- `--size, -s <n>` - Size for thumbnail (default: 200)

### Alternative: Using Escript

You can also build an escript for a standalone executable:

```bash
# Build the escript
mix escript.build

# Run it directly
./ex_image_resizer resize input.jpg output.jpg --width 800 --height 600
```

The escript can be copied to any location in your PATH for system-wide access.

## Development

### Setup

You can use either `mix` commands directly or the provided `Makefile` for convenience:

**Using Makefile (recommended):**
```bash
# Install dependencies and compile
make setup

# Or step by step
make compile
```

**Using mix directly:**
```bash
# Install dependencies
mix deps.get

# Compile Rust NIFs
mix compile
```

### Testing

**Using Makefile:**
```bash
# Run tests
make test

# Run with coverage
make test-cover
```

**Using mix directly:**
```bash
# Run tests
mix test

# Run with coverage
mix test --cover
```

### Other Makefile Commands

The Makefile provides convenient shortcuts for common operations:

```bash
make help          # Show all available commands
make release       # Create development release
make release-prod  # Create production release
make clean         # Clean build artifacts
make dialyzer      # Run Dialyzer type checking
make format        # Format code
```

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add some amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request
