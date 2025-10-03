// native/image_resizer/src/lib.rs
use image::{imageops::FilterType, ImageFormat, ImageReader};
use rustler::{Binary, Env, Error, NewBinary};
use std::io::Cursor;

// Type aliases for better readability
type ImageBinary<'a> = rustler::types::Binary<'a>;
type ImageResult<T> = Result<T, Error>;
type NifResult<'a> = Result<(rustler::Atom, Binary<'a>), Error>;

mod atoms {
    rustler::atoms! {
        ok,
        error,
        invalid_input,
        decode_error,
        encode_error,
    }
}

#[rustler::nif(schedule = "DirtyCpu")]
fn resize_image<'a>(
    env: Env<'a>,
    image_data: ImageBinary<'a>,
    width: u32,
    height: u32,
    format: String,
) -> NifResult<'a> {
    // Decode the image
    let img = ImageReader::new(Cursor::new(&*image_data))
        .with_guessed_format()
        .map_err(|_| Error::Atom("invalid_input"))?
        .decode()
        .map_err(|_| Error::Atom("decode_error"))?;

    // Resize the image
    let resized = img.resize(width, height, FilterType::Lanczos3);

    // Encode to specified format
    let output_format = match format.to_lowercase().as_str() {
        "jpg" | "jpeg" => ImageFormat::Jpeg,
        "png" => ImageFormat::Png,
        "gif" => ImageFormat::Gif,
        "bmp" => ImageFormat::Bmp,
        "webp" => ImageFormat::WebP,
        _ => ImageFormat::Png,
    };

    let mut buffer = Cursor::new(Vec::new());
    resized
        .write_to(&mut buffer, output_format)
        .map_err(|_| Error::Atom("encode_error"))?;

    let data = buffer.into_inner();
    let mut binary = NewBinary::new(env, data.len());
    binary.as_mut_slice().copy_from_slice(&data);
    Ok((atoms::ok(), binary.into()))
}

#[rustler::nif(schedule = "DirtyCpu")]
fn resize_file(
    input_path: String,
    output_path: String,
    width: u32,
    height: u32,
) -> Result<rustler::Atom, Error> {
    // Load image from file
    let img = ImageReader::open(&input_path)
        .map_err(|_| Error::Atom("invalid_input"))?
        .with_guessed_format()
        .map_err(|_| Error::Atom("invalid_input"))?
        .decode()
        .map_err(|_| Error::Atom("decode_error"))?;

    // Resize
    let resized = img.resize(width, height, FilterType::Lanczos3);

    // Save to file
    resized
        .save(&output_path)
        .map_err(|_| Error::Atom("encode_error"))?;

    Ok(atoms::ok())
}

#[rustler::nif(schedule = "DirtyCpu")]
fn create_thumbnail<'a>(env: Env<'a>, image_data: ImageBinary<'a>, size: u32) -> NifResult<'a> {
    let img = ImageReader::new(Cursor::new(&*image_data))
        .with_guessed_format()
        .map_err(|_| Error::Atom("invalid_input"))?
        .decode()
        .map_err(|_| Error::Atom("decode_error"))?;

    // Create thumbnail (fast method)
    let thumbnail = img.thumbnail(size, size);

    let mut buffer = Cursor::new(Vec::new());
    thumbnail
        .write_to(&mut buffer, ImageFormat::Jpeg)
        .map_err(|_| Error::Atom("encode_error"))?;

    let data = buffer.into_inner();
    let mut binary = NewBinary::new(env, data.len());
    binary.as_mut_slice().copy_from_slice(&data);
    Ok((atoms::ok(), binary.into()))
}

#[rustler::nif(schedule = "DirtyCpu")]
fn get_dimensions<'a>(image_data: ImageBinary<'a>) -> ImageResult<(rustler::Atom, u32, u32)> {
    let img = ImageReader::new(Cursor::new(&*image_data))
        .with_guessed_format()
        .map_err(|_| Error::Atom("invalid_input"))?
        .decode()
        .map_err(|_| Error::Atom("decode_error"))?;

    Ok((atoms::ok(), img.width(), img.height()))
}

rustler::init!("Elixir.ExImageResizer");
