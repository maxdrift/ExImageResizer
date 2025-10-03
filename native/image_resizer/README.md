# Image Resizer NIF

High-performance Rust NIF for image processing operations in Elixir.

## Features

- **Image resizing** with Lanczos3 filtering
- **Thumbnail generation** with optimized algorithms
- **Dimension detection** for various image formats
- **Format support**: JPEG, PNG, GIF, BMP, WebP
- **Memory efficient** binary data handling

## Architecture

This NIF provides the core image processing functions:

- `resize_image/4` - Resize image from binary data
- `resize_file/4` - Resize image file directly
- `create_thumbnail/2` - Create thumbnail from binary data
- `get_dimensions/1` - Get image dimensions

## Dependencies

- **image** - Rust image processing library
- **rustler** - Elixir NIF framework

## Building

The NIF builds automatically with your Elixir project:

```bash
mix compile
```

## Usage in Elixir

```elixir
defmodule ExImageResizer do
  use Rustler, otp_app: :ex_image_resizer, crate: "image_resizer"

  # NIF functions (overridden when loaded)
  def resize_image(_data, _w, _h, _format), do: :erlang.nif_error(:nif_not_loaded)
  def resize_file(_input, _output, _w, _h), do: :erlang.nif_error(:nif_not_loaded)
  def create_thumbnail(_data, _size), do: :erlang.nif_error(:nif_not_loaded)
  def get_dimensions(_data), do: :erlang.nif_error(:nif_not_loaded)
end
```

## Performance

- **Lanczos3 filtering** for high-quality resizing
- **Optimized thumbnail generation** using `image::thumbnail()`
- **Efficient memory usage** with `Cursor` and `NewBinary`
- **Dirty CPU scheduling** for long-running operations

## Error Handling

The NIF returns structured errors:
- `:invalid_input` - Invalid image data or parameters
- `:decode_error` - Failed to decode image
- `:encode_error` - Failed to encode output

## Development

```bash
# Test the NIF
cargo test

# Build for development
cargo build

# Build optimized release
cargo build --release
```
