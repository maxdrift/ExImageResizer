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

ExImageResizer supports four different resize types to handle various use cases:

- **`:fit`** - Resize to fit within dimensions (maintains aspect ratio)
- **`:fill`** - Resize to fill dimensions exactly (maintains aspect ratio, crops excess)
- **`:exact`** - Resize to exact dimensions (ignores aspect ratio)
- **`:thumbnail`** - Create thumbnail (fast, maintains aspect ratio)

### Basic Image Resizing

```elixir
# Resize from binary data (defaults to :fit)
{:ok, image_data} = File.read("input.jpg")
{:ok, resized} = ExImageResizer.resize(image_data, 800, 600, "jpg")

# Resize with specific type
{:ok, resized} = ExImageResizer.resize_image_with_type(image_data, 800, 600, "jpg", :fill)

# Resize file directly
ExImageResizer.resize_file!("input.jpg", "output.jpg", 800, 600)
```

### Convenience Functions for Each Resize Type

```elixir
# Fit resize (maintains aspect ratio, fits within bounds)
{:ok, fit_resized} = ExImageResizer.resize_fit(image_data, 800, 600, "jpg")

# Fill resize (maintains aspect ratio, fills bounds, may crop)
{:ok, fill_resized} = ExImageResizer.resize_fill(image_data, 800, 600, "jpg")

# Exact resize (ignores aspect ratio)
{:ok, exact_resized} = ExImageResizer.resize_exact(image_data, 800, 600, "jpg")

# Thumbnail (fast, maintains aspect ratio)
{:ok, thumbnail} = ExImageResizer.resize_thumbnail(image_data, 200, 200, "jpg")
```

### File Operations

```elixir
# File operations with specific resize types
ExImageResizer.resize_file_fit("input.jpg", "output_fit.jpg", 800, 600)
ExImageResizer.resize_file_fill("input.jpg", "output_fill.jpg", 800, 600)
ExImageResizer.resize_file_exact("input.jpg", "output_exact.jpg", 800, 600)
ExImageResizer.resize_file_thumbnail("input.jpg", "output_thumb.jpg", 200, 200)
```

### Thumbnail Generation

```elixir
# Create thumbnail (legacy function)
{:ok, image_data} = File.read("photo.jpg")
{:ok, thumbnail} = ExImageResizer.thumbnail(image_data, 150)
```

### Image Information

```elixir
# Get image dimensions
{:ok, image_data} = File.read("image.png")
{:ok, width, height} = ExImageResizer.get_dimensions(image_data)

# Get structured image info
{:ok, info} = ExImageResizer.info(image_data)
# => {:ok, %{width: 1920, height: 1080}}
```

### Supported Formats

- **Input**: JPEG, PNG, GIF, BMP, WebP
- **Output**: JPEG, PNG, GIF, BMP, WebP

## API Reference

### Core Functions

- `resize_image/4` - Resize image from binary data (defaults to :fit)
- `resize_image_with_type/5` - Resize image with specified resize type
- `resize_file/4` - Resize image file directly (defaults to :fit)
- `resize_file_with_type/5` - Resize image file with specified resize type
- `create_thumbnail/2` - Create thumbnail from binary data
- `get_dimensions/1` - Get image dimensions

### Resize Type Functions

- `resize_fit/4` - Resize to fit within dimensions (maintains aspect ratio)
- `resize_fill/4` - Resize to fill dimensions exactly (maintains aspect ratio, crops excess)
- `resize_exact/4` - Resize to exact dimensions (ignores aspect ratio)
- `resize_thumbnail/4` - Create thumbnail (fast, maintains aspect ratio)

### File Resize Type Functions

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

- Elixir 1.11+
- Rust 1.70+ (for compilation)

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
   ```bash
   # Navigate to the release directory
   cd _build/prod/rel/ex_image_resizer

   # Method 1: Use eval command directly
   ./bin/ex_image_resizer eval 'ExImageResizer.CLI.main(["resize", "input.jpg", "output.jpg", "--width", "800", "--height", "600"])'
   ./bin/ex_image_resizer eval 'ExImageResizer.CLI.main(["info", "input.jpg"])'
   ./bin/ex_image_resizer eval 'ExImageResizer.CLI.main(["thumbnail", "input.jpg", "thumb.jpg", "--size", "150"])'

   # Method 2: Use the wrapper script (copy from rel/scripts/ex_image_resizer_cli.sh)
   # Copy the wrapper script to the release directory:
   cp ../../../../rel/scripts/ex_image_resizer_cli.sh ./ex_image_resizer_cli
   chmod +x ./ex_image_resizer_cli

   # Then use it like a normal CLI:
   ./ex_image_resizer_cli resize input.jpg output.jpg --width 800 --height 600
   ./ex_image_resizer_cli info input.jpg
   ./ex_image_resizer_cli thumbnail input.jpg thumb.jpg --size 150
   ```

4. **Optional: Add to PATH** for system-wide access:
   ```bash
   # Create a symlink to the wrapper script
   sudo ln -s $(pwd)/ex_image_resizer_cli /usr/local/bin/ex_image_resizer

   # Now you can use it from anywhere:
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
        include_executables_for: [:unix]  # or [:windows] for Windows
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

```bash
# Resize with different resize types
./bin/ex_image_resizer resize input.jpg output.jpg --width 800 --height 600 --type fit
./bin/ex_image_resizer resize input.jpg output.jpg --width 800 --height 600 --type fill
./bin/ex_image_resizer resize input.jpg output.jpg --width 800 --height 600 --type exact

# Specify output format
./bin/ex_image_resizer resize input.jpg output.png --width 800 --height 600 --format png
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
