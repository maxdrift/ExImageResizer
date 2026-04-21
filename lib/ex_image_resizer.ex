defmodule ExImageResizer do
  @moduledoc """
  Elixir wrapper for Rust-based image resizing NIF.
  """

  version = Mix.Project.config()[:version]

  use RustlerPrecompiled,
    otp_app: :ex_image_resizer,
    crate: "image_resizer",
    base_url: "https://github.com/maxdrift/ExImageResizer/releases/download/v#{version}",
    # force_build is set by dependents via `config :rustler_precompiled, :force_build, ex_image_resizer: true`
    # or `RUSTLER_PRECOMPILED_FORCE_BUILD_ALL=1`.
    version: version,
    nif_versions: ~w(2.17),
    targets: ~w(
      aarch64-apple-darwin
      x86_64-apple-darwin
      x86_64-pc-windows-msvc
      x86_64-unknown-linux-gnu
      aarch64-unknown-linux-gnu
    )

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

  @doc false
  @spec extract_exif_json(binary()) :: {:ok, binary()} | {:error, atom()} | atom()
  def extract_exif_json(_image_data), do: :erlang.nif_error(:nif_not_loaded)

  @doc """
  Extract EXIF metadata from image bytes.

  Returns a map with EXIF tag names as string keys (e.g. `"Make"`, `"Model"`).
  When GPS tags are present, they are grouped under the `:gps` key (atom) as a nested map.
  """
  @spec exif(binary()) :: {:ok, map()} | {:error, atom()}
  def exif(image_data) when is_binary(image_data) do
    case normalize_result(extract_exif_json(image_data)) do
      {:ok, json} ->
        case Jason.decode(json) do
          {:ok, decoded} when is_map(decoded) ->
            gps = Map.get(decoded, "gps", %{})
            decoded = Map.delete(decoded, "gps")
            {:ok, Map.put(decoded, :gps, gps)}

          {:error, _} ->
            {:error, :invalid_exif_json}
        end

      {:error, reason} ->
        {:error, reason}
    end
  end

  # Helper function to normalize NIF error responses
  defp normalize_result(result) when is_atom(result), do: {:error, result}
  defp normalize_result(result), do: result

  # Helper function to normalize file operation results
  defp normalize_file_result(:ok), do: :ok
  defp normalize_file_result({:error, reason}), do: {:error, reason}
  defp normalize_file_result(reason) when is_atom(reason), do: {:error, reason}

  # Convenience functions with better error handling

  @doc """
  Resize image with automatic error handling.
  """
  @spec resize(binary(), non_neg_integer(), non_neg_integer(), String.t()) ::
          {:ok, binary()} | {:error, atom()}
  def resize(image_data, width, height, format \\ "png") do
    resize_image(image_data, width, height, format) |> normalize_result()
  end

  @doc """
  Resize image file with automatic error handling.
  """
  @spec resize_file!(String.t(), String.t(), non_neg_integer(), non_neg_integer()) ::
          :ok | no_return()
  def resize_file!(input_path, output_path, width, height) do
    case normalize_file_result(resize_file(input_path, output_path, width, height)) do
      :ok -> :ok
      {:error, reason} -> raise "Failed to resize image: #{reason}"
    end
  end

  @doc """
  Create thumbnail with automatic error handling.
  """
  @spec thumbnail(binary(), non_neg_integer()) :: {:ok, binary()} | {:error, atom()}
  def thumbnail(image_data, size \\ 200) do
    create_thumbnail(image_data, size) |> normalize_result()
  end

  @doc """
  Get image info.
  """
  @spec info(binary()) ::
          {:ok, %{width: non_neg_integer(), height: non_neg_integer()}} | {:error, atom()}
  def info(image_data) do
    case normalize_result(get_dimensions(image_data)) do
      {:ok, width, height} -> {:ok, %{width: width, height: height}}
      {:error, reason} -> {:error, reason}
    end
  end

  # Convenience functions for specific resize types

  @doc """
  Resize image to fit within dimensions (maintains aspect ratio).
  """
  @spec resize_fit(binary(), non_neg_integer(), non_neg_integer(), String.t()) ::
          {:ok, binary()} | {:error, atom()}
  def resize_fit(image_data, width, height, format \\ "png") do
    resize_image_with_type(image_data, width, height, format, "fit") |> normalize_result()
  end

  @doc """
  Resize image to fill dimensions exactly (maintains aspect ratio, crops excess).
  """
  @spec resize_fill(binary(), non_neg_integer(), non_neg_integer(), String.t()) ::
          {:ok, binary()} | {:error, atom()}
  def resize_fill(image_data, width, height, format \\ "png") do
    resize_image_with_type(image_data, width, height, format, "fill") |> normalize_result()
  end

  @doc """
  Resize image to exact dimensions (ignores aspect ratio).
  """
  @spec resize_exact(binary(), non_neg_integer(), non_neg_integer(), String.t()) ::
          {:ok, binary()} | {:error, atom()}
  def resize_exact(image_data, width, height, format \\ "png") do
    resize_image_with_type(image_data, width, height, format, "exact") |> normalize_result()
  end

  @doc """
  Create thumbnail (fast, maintains aspect ratio).
  """
  @spec resize_thumbnail(binary(), non_neg_integer(), non_neg_integer(), String.t()) ::
          {:ok, binary()} | {:error, atom()}
  def resize_thumbnail(image_data, width, height, format \\ "png") do
    resize_image_with_type(image_data, width, height, format, "thumbnail") |> normalize_result()
  end

  # File convenience functions

  @doc """
  Resize image file to fit within dimensions (maintains aspect ratio).
  """
  @spec resize_file_fit(String.t(), String.t(), non_neg_integer(), non_neg_integer()) ::
          :ok | {:error, atom()}
  def resize_file_fit(input_path, output_path, width, height) do
    normalize_file_result(resize_file_with_type(input_path, output_path, width, height, "fit"))
  end

  @doc """
  Resize image file to fill dimensions exactly (maintains aspect ratio, crops excess).
  """
  @spec resize_file_fill(String.t(), String.t(), non_neg_integer(), non_neg_integer()) ::
          :ok | {:error, atom()}
  def resize_file_fill(input_path, output_path, width, height) do
    normalize_file_result(resize_file_with_type(input_path, output_path, width, height, "fill"))
  end

  @doc """
  Resize image file to exact dimensions (ignores aspect ratio).
  """
  @spec resize_file_exact(String.t(), String.t(), non_neg_integer(), non_neg_integer()) ::
          :ok | {:error, atom()}
  def resize_file_exact(input_path, output_path, width, height) do
    normalize_file_result(resize_file_with_type(input_path, output_path, width, height, "exact"))
  end

  @doc """
  Create thumbnail file (fast, maintains aspect ratio).
  """
  @spec resize_file_thumbnail(String.t(), String.t(), non_neg_integer(), non_neg_integer()) ::
          :ok | {:error, atom()}
  def resize_file_thumbnail(input_path, output_path, width, height) do
    normalize_file_result(
      resize_file_with_type(input_path, output_path, width, height, "thumbnail")
    )
  end
end
