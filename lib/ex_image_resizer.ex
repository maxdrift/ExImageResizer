# lib/my_app/image_resizer.ex
defmodule ExImageResizer do
  @moduledoc """
  Elixir wrapper for Rust-based image resizing NIF.
  """

  use Rustler, otp_app: :ex_image_resizer, crate: "image_resizer"

  @doc """
  Resize an image from binary data.

  ## Examples

      iex> {:ok, image_data} = File.read("input.jpg")
      iex> ExImageResizer.resize(image_data, 200, 200, "jpg")
      {:ok, <<255, 216, 255, 224, ...>>}
  """
  @spec resize_image(binary(), non_neg_integer(), non_neg_integer(), String.t()) ::
          {:ok, binary()} | {:error, atom()} | atom()
  def resize_image(_image_data, _width, _height, _format), do: :erlang.nif_error(:nif_not_loaded)

  @doc """
  Resize an image file.

  ## Examples

      iex> ExImageResizer.resize_file("input.jpg", "output.jpg", 800, 600)
      :ok
  """
  @spec resize_file(String.t(), String.t(), non_neg_integer(), non_neg_integer()) ::
          :ok | {:error, atom()} | atom()
  def resize_file(_input_path, _output_path, _width, _height),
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
end
