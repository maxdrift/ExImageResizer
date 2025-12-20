defmodule ExImageResizer.CLI do
  @moduledoc """
  Command-line interface for ExImageResizer.

  Usage:
    ex_image_resizer resize <input> <output> --width <w> --height <h> [options]
    ex_image_resizer info <input>
    ex_image_resizer thumbnail <input> <output> --size <s>

  Options:
    --width, -w      Target width in pixels
    --height, -h     Target height in pixels
    --size, -s       Size for thumbnail (square)
    --type, -t       Resize type: fit, fill, exact, thumbnail (default: fit)
    --format, -f     Output format: jpg, png, gif, bmp, webp (default: auto-detect from output file)
  """

  @valid_resize_types ["fit", "fill", "exact", "thumbnail"]
  @valid_formats ["jpg", "jpeg", "png", "gif", "bmp", "webp"]

  @spec main(list()) :: no_return()
  def main(args) do
    args
    |> parse_args()
    |> process()
  end

  defp parse_args(args) do
    {opts, args, _invalid} =
      OptionParser.parse(args,
        strict: [
          width: :integer,
          height: :integer,
          size: :integer,
          type: :string,
          format: :string,
          help: :boolean
        ],
        aliases: [
          w: :width,
          h: :height,
          s: :size,
          t: :type,
          f: :format
        ]
      )

    {opts, args}
  end

  @spec process({keyword(), list()}) :: no_return()
  defp process({opts, args}) do
    cond do
      opts[:help] || args == [] ->
        print_help()
        System.halt(0)

      hd(args) == "resize" ->
        process_resize(tl(args), opts)

      hd(args) == "info" ->
        process_info(tl(args))

      hd(args) == "thumbnail" ->
        process_thumbnail(tl(args), opts)

      true ->
        IO.puts(:stderr, "Unknown command: #{hd(args)}")
        print_help()
        System.halt(1)
    end
  end

  @spec process_resize(list(), keyword()) :: no_return()
  defp process_resize(args, opts) do
    case args do
      [input, output] ->
        width = Keyword.get(opts, :width)
        height = Keyword.get(opts, :height)
        resize_type = Keyword.get(opts, :type, "fit")
        format = Keyword.get(opts, :format) || detect_format(output)

        cond do
          is_nil(width) or is_nil(height) ->
            IO.puts(:stderr, "Error: --width and --height are required for resize")
            System.halt(1)

          not Enum.member?(@valid_resize_types, resize_type) ->
            IO.puts(
              :stderr,
              "Error: Invalid resize type. Must be one of: #{Enum.join(@valid_resize_types, ", ")}"
            )

            System.halt(1)

          not File.exists?(input) ->
            IO.puts(:stderr, "Error: Input file does not exist: #{input}")
            System.halt(1)

          true ->
            resize_file(input, output, width, height, resize_type, format)
        end

      _ ->
        IO.puts(:stderr, "Error: resize requires input and output file paths")
        print_help()
        System.halt(1)
    end
  end

  @spec process_info(list()) :: no_return()
  defp process_info(args) do
    case args do
      [input] ->
        if File.exists?(input) do
          show_info(input)
        else
          IO.puts(:stderr, "Error: Input file does not exist: #{input}")
          System.halt(1)
        end

      _ ->
        IO.puts(:stderr, "Error: info requires an input file path")
        print_help()
        System.halt(1)
    end
  end

  @spec process_thumbnail(list(), keyword()) :: no_return()
  defp process_thumbnail(args, opts) do
    case args do
      [input, output] ->
        size = Keyword.get(opts, :size, 200)
        format = Keyword.get(opts, :format) || detect_format(output)

        if File.exists?(input) do
          create_thumbnail_file(input, output, size, format)
        else
          IO.puts(:stderr, "Error: Input file does not exist: #{input}")
          System.halt(1)
        end

      _ ->
        IO.puts(:stderr, "Error: thumbnail requires input and output file paths")
        print_help()
        System.halt(1)
    end
  end

  @spec resize_file(
          String.t(),
          String.t(),
          non_neg_integer(),
          non_neg_integer(),
          String.t(),
          String.t()
        ) ::
          no_return()
  defp resize_file(input, output, width, height, resize_type, _format) do
    case ExImageResizer.resize_file_with_type(input, output, width, height, resize_type) do
      :ok ->
        IO.puts("Successfully resized #{input} to #{output} (#{width}x#{height}, #{resize_type})")
        System.halt(0)

      {:error, reason} ->
        IO.puts(:stderr, "Error: Failed to resize image: #{reason}")
        System.halt(1)

      reason when is_atom(reason) ->
        IO.puts(:stderr, "Error: Failed to resize image: #{reason}")
        System.halt(1)
    end
  end

  @spec show_info(String.t()) :: no_return()
  defp show_info(input) do
    case File.read(input) do
      {:ok, image_data} ->
        case ExImageResizer.info(image_data) do
          {:ok, %{width: width, height: height}} ->
            IO.puts("Image: #{input}")
            IO.puts("Dimensions: #{width}x#{height}")
            System.halt(0)

          {:error, reason} ->
            IO.puts(:stderr, "Error: Failed to read image info: #{reason}")
            System.halt(1)
        end

      {:error, reason} ->
        IO.puts(:stderr, "Error: Failed to read file: #{reason}")
        System.halt(1)
    end
  end

  @spec create_thumbnail_file(String.t(), String.t(), non_neg_integer(), String.t()) ::
          no_return()
  defp create_thumbnail_file(input, output, size, _format) do
    case ExImageResizer.resize_file_thumbnail(input, output, size, size) do
      :ok ->
        IO.puts("Successfully created thumbnail #{output} (#{size}x#{size})")
        System.halt(0)

      {:error, reason} ->
        IO.puts(:stderr, "Error: Failed to create thumbnail: #{reason}")
        System.halt(1)
    end
  end

  defp detect_format(file_path) do
    file_path
    |> Path.extname()
    |> String.downcase()
    |> String.trim_leading(".")
    |> case do
      "jpg" -> "jpg"
      "jpeg" -> "jpg"
      ext when ext in @valid_formats -> ext
      _ -> "jpg"
    end
  end

  defp print_help do
    IO.puts("""
    ExImageResizer - High-performance image resizing utility

    Usage:
      ex_image_resizer resize <input> <output> --width <w> --height <h> [options]
      ex_image_resizer info <input>
      ex_image_resizer thumbnail <input> <output> [--size <s>]

    Commands:
      resize      Resize an image file
      info        Show image dimensions
      thumbnail   Create a square thumbnail

    Options:
      --width, -w <n>      Target width in pixels (required for resize)
      --height, -h <n>     Target height in pixels (required for resize)
      --size, -s <n>       Size for thumbnail (default: 200)
      --type, -t <type>    Resize type: fit, fill, exact, thumbnail (default: fit)
      --format, -f <fmt>   Output format: jpg, png, gif, bmp, webp (default: auto-detect)
      --help               Show this help message

    Resize Types:
      fit        Resize to fit within dimensions (maintains aspect ratio)
      fill       Resize to fill dimensions exactly (maintains aspect ratio, crops excess)
      exact      Resize to exact dimensions (ignores aspect ratio)
      thumbnail  Create thumbnail (fast, maintains aspect ratio)

    Examples:
      ex_image_resizer resize input.jpg output.jpg --width 800 --height 600
      ex_image_resizer resize input.jpg output.jpg --width 800 --height 600 --type fill
      ex_image_resizer info input.jpg
      ex_image_resizer thumbnail input.jpg thumb.jpg --size 150
    """)
  end
end
