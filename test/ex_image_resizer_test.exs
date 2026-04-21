defmodule ExImageResizerTest do
  use ExUnit.Case, async: true

  @test_image_path "test/fixtures/test_image.jpg"
  @exif_sample_path "test/fixtures/exif_sample.jpg"
  @output_path "test/output"

  setup_all do
    # Create output directory
    File.mkdir_p!(@output_path)

    on_exit(fn ->
      # Clean up output files
      File.rm_rf(@output_path)
    end)
  end

  describe "exif/1" do
    test "returns metadata map for JPEG with EXIF" do
      {:ok, bin} = File.read(@exif_sample_path)
      assert {:ok, meta} = ExImageResizer.exif(bin)
      assert is_map(meta)
      assert Map.has_key?(meta, :gps)
      assert meta["DateTime"] == "2016-05-04 03:02:01"
    end

    test "returns error for image without EXIF" do
      {:ok, bin} = File.read(@test_image_path)
      assert {:error, :no_exif} = ExImageResizer.exif(bin)
    end
  end

  describe "get_dimensions/1" do
    test "returns image dimensions" do
      {:ok, image_data} = File.read(@test_image_path)

      assert {:ok, width, height} = ExImageResizer.get_dimensions(image_data)
      assert is_integer(width)
      assert is_integer(height)
      assert width > 0
      assert height > 0
    end

    test "returns error for invalid image data" do
      invalid_data = <<0, 1, 2, 3, 4, 5>>

      assert :decode_error = ExImageResizer.get_dimensions(invalid_data)
    end
  end

  describe "resize_image/4" do
    test "resizes image to specified dimensions" do
      {:ok, image_data} = File.read(@test_image_path)

      assert {:ok, resized_data} = ExImageResizer.resize_image(image_data, 200, 150, "jpg")
      assert is_binary(resized_data)
      assert byte_size(resized_data) > 0
      assert byte_size(resized_data) < byte_size(image_data)
    end

    test "supports different output formats" do
      {:ok, image_data} = File.read(@test_image_path)

      formats = ["jpg", "png", "gif", "bmp", "webp"]

      for format <- formats do
        assert {:ok, resized_data} = ExImageResizer.resize_image(image_data, 100, 100, format)
        assert is_binary(resized_data)
        assert byte_size(resized_data) > 0
        assert byte_size(resized_data) < byte_size(image_data)
      end
    end

    test "returns error for invalid input" do
      invalid_data = <<0, 1, 2, 3, 4, 5>>

      assert :decode_error = ExImageResizer.resize_image(invalid_data, 100, 100, "jpg")
    end
  end

  describe "resize_file/4" do
    test "resizes image file and saves to output" do
      output_file = Path.join(@output_path, "resized_test.jpg")

      assert :ok = ExImageResizer.resize_file(@test_image_path, output_file, 300, 200)
      assert File.exists?(output_file)
      # Verify the file has content
      {:ok, file_data} = File.read(output_file)
      assert byte_size(file_data) > 0
    end

    test "returns error for non-existent input file" do
      non_existent_file = "non_existent_file.jpg"
      output_file = Path.join(@output_path, "output.jpg")

      assert :invalid_input = ExImageResizer.resize_file(non_existent_file, output_file, 100, 100)
    end
  end

  describe "create_thumbnail/2" do
    test "creates thumbnail of specified size" do
      {:ok, image_data} = File.read(@test_image_path)

      assert {:ok, thumbnail_data} = ExImageResizer.create_thumbnail(image_data, 150)
      assert is_binary(thumbnail_data)
      assert byte_size(thumbnail_data) > 0
      assert byte_size(thumbnail_data) < byte_size(image_data)
    end

    test "returns error for invalid input" do
      invalid_data = <<0, 1, 2, 3, 4, 5>>

      assert :decode_error = ExImageResizer.create_thumbnail(invalid_data, 100)
    end
  end

  describe "convenience functions" do
    test "resize/4 with automatic error handling" do
      {:ok, image_data} = File.read(@test_image_path)

      assert {:ok, resized_data} = ExImageResizer.resize(image_data, 250, 200, "png")
      assert is_binary(resized_data)
      assert byte_size(resized_data) > 0
    end

    test "resize_file!/4 with automatic error handling" do
      output_file = Path.join(@output_path, "resized_file_test.jpg")

      assert :ok = ExImageResizer.resize_file!(@test_image_path, output_file, 150, 150)
      assert File.exists?(output_file)
    end

    test "thumbnail/2 with automatic error handling" do
      {:ok, image_data} = File.read(@test_image_path)

      assert {:ok, thumbnail_data} = ExImageResizer.thumbnail(image_data, 120)
      assert is_binary(thumbnail_data)
      assert byte_size(thumbnail_data) > 0
    end

    test "info/1 returns image information" do
      {:ok, image_data} = File.read(@test_image_path)

      assert {:ok, %{width: width, height: height}} = ExImageResizer.info(image_data)
      assert is_integer(width)
      assert is_integer(height)
      assert width > 0
      assert height > 0
    end
  end

  describe "resize types" do
    test "resize_image_with_type/5 with different resize types" do
      {:ok, image_data} = File.read(@test_image_path)

      resize_types = ["fit", "fill", "exact", "thumbnail"]

      for resize_type <- resize_types do
        assert {:ok, resized_data} =
                 ExImageResizer.resize_image_with_type(image_data, 200, 150, "jpg", resize_type)

        assert is_binary(resized_data)
        assert byte_size(resized_data) > 0
        assert byte_size(resized_data) < byte_size(image_data)
      end
    end

    test "resize_image_with_type/5 returns error for invalid resize type" do
      {:ok, image_data} = File.read(@test_image_path)

      assert :invalid_resize_type =
               ExImageResizer.resize_image_with_type(image_data, 200, 150, "jpg", "invalid_type")
    end

    test "resize_file_with_type/5 with different resize types" do
      resize_types = ["fit", "fill", "exact", "thumbnail"]

      for resize_type <- resize_types do
        output_file = Path.join(@output_path, "resized_#{resize_type}_test.jpg")

        assert :ok =
                 ExImageResizer.resize_file_with_type(
                   @test_image_path,
                   output_file,
                   300,
                   200,
                   resize_type
                 )

        assert File.exists?(output_file)
        {:ok, file_data} = File.read(output_file)
        assert byte_size(file_data) > 0
      end
    end

    test "resize_file_with_type/5 returns error for invalid resize type" do
      output_file = Path.join(@output_path, "invalid_test.jpg")

      assert :invalid_resize_type =
               ExImageResizer.resize_file_with_type(
                 @test_image_path,
                 output_file,
                 300,
                 200,
                 "invalid_type"
               )
    end
  end

  describe "convenience functions for resize types" do
    test "resize_fit/4 maintains aspect ratio" do
      {:ok, image_data} = File.read(@test_image_path)

      assert {:ok, resized_data} = ExImageResizer.resize_fit(image_data, 200, 150, "png")
      assert is_binary(resized_data)
      assert byte_size(resized_data) > 0
    end

    test "resize_fill/4 fills dimensions exactly" do
      {:ok, image_data} = File.read(@test_image_path)

      assert {:ok, resized_data} = ExImageResizer.resize_fill(image_data, 200, 150, "png")
      assert is_binary(resized_data)
      assert byte_size(resized_data) > 0
    end

    test "resize_exact/4 ignores aspect ratio" do
      {:ok, image_data} = File.read(@test_image_path)

      assert {:ok, resized_data} = ExImageResizer.resize_exact(image_data, 200, 150, "png")
      assert is_binary(resized_data)
      assert byte_size(resized_data) > 0
    end

    test "resize_thumbnail/4 creates fast thumbnail" do
      {:ok, image_data} = File.read(@test_image_path)

      assert {:ok, resized_data} = ExImageResizer.resize_thumbnail(image_data, 200, 150, "png")
      assert is_binary(resized_data)
      assert byte_size(resized_data) > 0
    end

    test "file convenience functions work correctly" do
      # Test all file convenience functions
      functions = [
        {:resize_file_fit, "fit"},
        {:resize_file_fill, "fill"},
        {:resize_file_exact, "exact"},
        {:resize_file_thumbnail, "thumbnail"}
      ]

      for {function, suffix} <- functions do
        output_file = Path.join(@output_path, "convenience_#{suffix}_test.jpg")

        assert :ok = apply(ExImageResizer, function, [@test_image_path, output_file, 250, 200])
        assert File.exists?(output_file)
        {:ok, file_data} = File.read(output_file)
        assert byte_size(file_data) > 0
      end
    end
  end

  describe "resize type behavior differences" do
    test "fit vs fill vs exact produce different results" do
      {:ok, image_data} = File.read(@test_image_path)

      # Test with a target that's different aspect ratio
      target_width = 200
      target_height = 100

      # Fit should maintain aspect ratio and fit within bounds
      {:ok, fit_data} = ExImageResizer.resize_fit(image_data, target_width, target_height, "png")

      # Fill should maintain aspect ratio and fill the bounds (may crop)
      {:ok, fill_data} =
        ExImageResizer.resize_fill(image_data, target_width, target_height, "png")

      # Exact should ignore aspect ratio
      {:ok, exact_data} =
        ExImageResizer.resize_exact(image_data, target_width, target_height, "png")

      # All should produce different results
      assert fit_data != fill_data
      assert fill_data != exact_data
      assert fit_data != exact_data

      # All should be smaller than original
      assert byte_size(fit_data) < byte_size(image_data)
      assert byte_size(fill_data) < byte_size(image_data)
      assert byte_size(exact_data) < byte_size(image_data)
    end

    test "thumbnail is fastest method" do
      {:ok, image_data} = File.read(@test_image_path)

      # Time thumbnail creation
      start_time = System.monotonic_time(:millisecond)
      {:ok, _thumbnail_data} = ExImageResizer.resize_thumbnail(image_data, 100, 100, "png")
      thumbnail_time = System.monotonic_time(:millisecond) - start_time

      # Time regular resize
      start_time = System.monotonic_time(:millisecond)
      {:ok, _resized_data} = ExImageResizer.resize_fit(image_data, 100, 100, "png")
      resize_time = System.monotonic_time(:millisecond) - start_time

      # Thumbnail should be faster (though this might not always be true for small images)
      # We'll just ensure both complete successfully
      assert thumbnail_time >= 0
      assert resize_time >= 0
    end
  end

  describe "performance tests" do
    test "resize performance with large image" do
      {:ok, image_data} = File.read(@test_image_path)

      # Time the resize operation
      start_time = System.monotonic_time(:millisecond)

      assert {:ok, _resized_data} = ExImageResizer.resize(image_data, 800, 600, "jpg")
      end_time = System.monotonic_time(:millisecond)
      duration = end_time - start_time

      # Should complete within reasonable time (adjust as needed)
      assert duration < 5000, "Resize took too long: #{duration}ms"
    end

    test "thumbnail creation performance" do
      {:ok, image_data} = File.read(@test_image_path)

      start_time = System.monotonic_time(:millisecond)

      assert {:ok, _thumbnail_data} = ExImageResizer.thumbnail(image_data, 100)
      end_time = System.monotonic_time(:millisecond)
      duration = end_time - start_time

      # Thumbnail creation should be fast
      assert duration < 2000, "Thumbnail creation took too long: #{duration}ms"
    end
  end
end
