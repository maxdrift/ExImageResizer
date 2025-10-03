# ExImageResizer

A high-performance Elixir library for image resizing powered by Rust NIFs. Built on top of the `image` crate for fast, memory-efficient image processing.

## Features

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

### Basic Image Resizing

```elixir
# Resize from binary data
{:ok, image_data} = File.read("input.jpg")
{:ok, resized} = ExImageResizer.resize(image_data, 800, 600, "jpg")

# Resize file directly
ExImageResizer.resize_file!("input.jpg", "output.jpg", 800, 600)
```

### Thumbnail Generation

```elixir
# Create thumbnail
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

- `resize_image/4` - Resize image from binary data
- `resize_file/4` - Resize image file directly
- `create_thumbnail/2` - Create thumbnail from binary data
- `get_dimensions/1` - Get image dimensions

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
