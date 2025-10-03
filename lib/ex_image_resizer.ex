# lib/my_app/image_resizer.ex
defmodule ExImageResizer do
  @moduledoc """
  Elixir wrapper for Rust-based image resizing NIF.
  """

  use Rustler, otp_app: :ex_image_resizer, crate: "image_resizer"

  @doc """
  Resize an image from binary data using fit resize (maintains aspect ratio).

  ## Examples

      iex> {:ok, image_data} = File.read("input.jpg")
      iex> ExImageResizer.resize_image(image_data, 200, 200, "jpg")
      {:ok, <<255, 216, 255, 224, ...>>}
  """
  @spec resize_image(binary(), non_neg_integer(), non_neg_integer(), String.t()) ::
          {:ok, binary()} | {:error, atom()} | atom()
  def resize_image(_image_data, _width, _height, _format), do: :erlang.nif_error(:nif_not_loaded)

  @doc """
  Resize an image from binary data with specified resize type.

  ## Resize Types

  - `:fit` - Resize to fit within dimensions (maintains aspect ratio)
  - `:fill` - Resize to fill dimensions exactly (maintains aspect ratio, crops excess)
  - `:exact` - Resize to exact dimensions (ignores aspect ratio)
  - `:thumbnail` - Create thumbnail (fast, maintains aspect ratio)

  ## Examples

      iex> {:ok, image_data} = File.read("input.jpg")
      iex> ExImageResizer.resize_image_with_type(image_data, 200, 200, "jpg", "fit")
      {:ok, <<255, 216, 255, 224, ...>>}

      iex> ExImageResizer.resize_image_with_type(image_data, 200, 200, "jpg", "fill")
      {:ok, <<255, 216, 255, 224, ...>>}
  """
  @spec resize_image_with_type(
          binary(),
          non_neg_integer(),
          non_neg_integer(),
          String.t(),
          String.t()
        ) ::
          {:ok, binary()} | {:error, atom()} | atom()
  def resize_image_with_type(_image_data, _width, _height, _format, _resize_type),
    do: :erlang.nif_error(:nif_not_loaded)

  @doc """
  Resize an image file using fit resize (maintains aspect ratio).

  ## Examples

      iex> ExImageResizer.resize_file("input.jpg", "output.jpg", 800, 600)
      :ok
  """
  @spec resize_file(String.t(), String.t(), non_neg_integer(), non_neg_integer()) ::
          :ok | {:error, atom()} | atom()
  def resize_file(_input_path, _output_path, _width, _height),
    do: :erlang.nif_error(:nif_not_loaded)

  @doc """
  Resize an image file with specified resize type.

  ## Resize Types

  - `:fit` - Resize to fit within dimensions (maintains aspect ratio)
  - `:fill` - Resize to fill dimensions exactly (maintains aspect ratio, crops excess)
  - `:exact` - Resize to exact dimensions (ignores aspect ratio)
  - `:thumbnail` - Create thumbnail (fast, maintains aspect ratio)

  ## Examples

      iex> ExImageResizer.resize_file_with_type("input.jpg", "output.jpg", 800, 600, "fit")
      :ok

      iex> ExImageResizer.resize_file_with_type("input.jpg", "output.jpg", 800, 600, "fill")
      :ok
  """
  @spec resize_file_with_type(
          String.t(),
          String.t(),
          non_neg_integer(),
          non_neg_integer(),
          String.t()
        ) ::
          :ok | {:error, atom()} | atom()
  def resize_file_with_type(_input_path, _output_path, _width, _height, _resize_type),
    do: :erlang.nif_error(:nif_not_loaded)

  @doc """
  Create a thumbnail from binary data.

  ## Examples

      iex> {:ok, image_data} = File.read("photo.jpg")
      iex> ExImageResizer.create_thumbnail(image_data, 150)
      {:ok, <<255, 216, 255, 224, ...>>}
  """
  @spec create_thumbnail(binary(), non_neg_integer()) ::
          {:ok, binary()} | {:error, atom()} | atom()
  def create_thumbnail(_image_data, _size), do: :erlang.nif_error(:nif_not_loaded)

  @doc """
  Get image dimensions from binary data.

  ## Examples

      iex> {:ok, image_data} = File.read("image.png")
      iex> ExImageResizer.get_dimensions(image_data)
      {:ok, 1920, 1080}
  """
  @spec get_dimensions(binary()) ::
          {:ok, non_neg_integer(), non_neg_integer()} | {:error, atom()} | atom()
  def get_dimensions(_image_data), do: :erlang.nif_error(:nif_not_loaded)

  # Convenience functions with better error handling

  @doc """
  Resize image with automatic error handling.
  """
  @spec resize(binary(), non_neg_integer(), non_neg_integer(), String.t()) ::
          {:ok, binary()} | {:error, atom()}
  def resize(image_data, width, height, format \\ "png") do
    case resize_image(image_data, width, height, format) do
      {:ok, resized_data} -> {:ok, resized_data}
      {:error, reason} -> {:error, reason}
      reason when is_atom(reason) -> {:error, reason}
    end
  end

  @doc """
  Resize image file with automatic error handling.
  """
  @spec resize_file!(String.t(), String.t(), non_neg_integer(), non_neg_integer()) ::
          :ok | no_return()
  def resize_file!(input_path, output_path, width, height) do
    case resize_file(input_path, output_path, width, height) do
      :ok -> :ok
      {:error, reason} -> raise "Failed to resize image: #{reason}"
      reason when is_atom(reason) -> raise "Failed to resize image: #{reason}"
    end
  end

  @doc """
  Create thumbnail with automatic error handling.
  """
  @spec thumbnail(binary(), non_neg_integer()) :: {:ok, binary()} | {:error, atom()}
  def thumbnail(image_data, size \\ 200) do
    case create_thumbnail(image_data, size) do
      {:ok, thumbnail_data} -> {:ok, thumbnail_data}
      {:error, reason} -> {:error, reason}
      reason when is_atom(reason) -> {:error, reason}
    end
  end

  @doc """
  Get image info.
  """
  @spec info(binary()) ::
          {:ok, %{width: non_neg_integer(), height: non_neg_integer()}} | {:error, atom()}
  def info(image_data) do
    case get_dimensions(image_data) do
      {:ok, width, height} -> {:ok, %{width: width, height: height}}
      {:error, reason} -> {:error, reason}
      reason when is_atom(reason) -> {:error, reason}
    end
  end

  # Convenience functions for specific resize types

  @doc """
  Resize image to fit within dimensions (maintains aspect ratio).
  """
  @spec resize_fit(binary(), non_neg_integer(), non_neg_integer(), String.t()) ::
          {:ok, binary()} | {:error, atom()}
  def resize_fit(image_data, width, height, format \\ "png") do
    case resize_image_with_type(image_data, width, height, format, "fit") do
      {:ok, resized_data} -> {:ok, resized_data}
      {:error, reason} -> {:error, reason}
      reason when is_atom(reason) -> {:error, reason}
    end
  end

  @doc """
  Resize image to fill dimensions exactly (maintains aspect ratio, crops excess).
  """
  @spec resize_fill(binary(), non_neg_integer(), non_neg_integer(), String.t()) ::
          {:ok, binary()} | {:error, atom()}
  def resize_fill(image_data, width, height, format \\ "png") do
    case resize_image_with_type(image_data, width, height, format, "fill") do
      {:ok, resized_data} -> {:ok, resized_data}
      {:error, reason} -> {:error, reason}
      reason when is_atom(reason) -> {:error, reason}
    end
  end

  @doc """
  Resize image to exact dimensions (ignores aspect ratio).
  """
  @spec resize_exact(binary(), non_neg_integer(), non_neg_integer(), String.t()) ::
          {:ok, binary()} | {:error, atom()}
  def resize_exact(image_data, width, height, format \\ "png") do
    case resize_image_with_type(image_data, width, height, format, "exact") do
      {:ok, resized_data} -> {:ok, resized_data}
      {:error, reason} -> {:error, reason}
      reason when is_atom(reason) -> {:error, reason}
    end
  end

  @doc """
  Create thumbnail (fast, maintains aspect ratio).
  """
  @spec resize_thumbnail(binary(), non_neg_integer(), non_neg_integer(), String.t()) ::
          {:ok, binary()} | {:error, atom()}
  def resize_thumbnail(image_data, width, height, format \\ "png") do
    case resize_image_with_type(image_data, width, height, format, "thumbnail") do
      {:ok, resized_data} -> {:ok, resized_data}
      {:error, reason} -> {:error, reason}
      reason when is_atom(reason) -> {:error, reason}
    end
  end

  # File convenience functions

  @doc """
  Resize image file to fit within dimensions (maintains aspect ratio).
  """
  @spec resize_file_fit(String.t(), String.t(), non_neg_integer(), non_neg_integer()) ::
          :ok | {:error, atom()}
  def resize_file_fit(input_path, output_path, width, height) do
    case resize_file_with_type(input_path, output_path, width, height, "fit") do
      :ok -> :ok
      {:error, reason} -> {:error, reason}
      reason when is_atom(reason) -> {:error, reason}
    end
  end

  @doc """
  Resize image file to fill dimensions exactly (maintains aspect ratio, crops excess).
  """
  @spec resize_file_fill(String.t(), String.t(), non_neg_integer(), non_neg_integer()) ::
          :ok | {:error, atom()}
  def resize_file_fill(input_path, output_path, width, height) do
    case resize_file_with_type(input_path, output_path, width, height, "fill") do
      :ok -> :ok
      {:error, reason} -> {:error, reason}
      reason when is_atom(reason) -> {:error, reason}
    end
  end

  @doc """
  Resize image file to exact dimensions (ignores aspect ratio).
  """
  @spec resize_file_exact(String.t(), String.t(), non_neg_integer(), non_neg_integer()) ::
          :ok | {:error, atom()}
  def resize_file_exact(input_path, output_path, width, height) do
    case resize_file_with_type(input_path, output_path, width, height, "exact") do
      :ok -> :ok
      {:error, reason} -> {:error, reason}
      reason when is_atom(reason) -> {:error, reason}
    end
  end

  @doc """
  Create thumbnail file (fast, maintains aspect ratio).
  """
  @spec resize_file_thumbnail(String.t(), String.t(), non_neg_integer(), non_neg_integer()) ::
          :ok | {:error, atom()}
  def resize_file_thumbnail(input_path, output_path, width, height) do
    case resize_file_with_type(input_path, output_path, width, height, "thumbnail") do
      :ok -> :ok
      {:error, reason} -> {:error, reason}
      reason when is_atom(reason) -> {:error, reason}
    end
  end
end
