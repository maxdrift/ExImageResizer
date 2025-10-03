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

## Development

### Setup

```bash
# Install dependencies
mix deps.get

# Compile Rust NIFs
mix compile
```

### Testing

```bash
# Run tests
mix test

# Run with coverage
mix test --cover
```

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add some amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request
