// native/image_resizer/src/lib.rs
use image::{imageops::FilterType, DynamicImage, ImageFormat, ImageReader};
use rustler::{Binary, Env, Error, NewBinary};
use std::io::Cursor;

// Type aliases for better readability
type ImageBinary<'a> = rustler::types::Binary<'a>;
type ImageResult<T> = Result<T, Error>;
type NifResult<'a> = Result<(rustler::Atom, Binary<'a>), Error>;

// Resize type enum
#[derive(Debug, Clone, Copy)]
pub enum ResizeType {
    Fit,       // Resize to fit within dimensions (maintains aspect ratio)
    Fill,      // Resize to fill dimensions exactly (maintains aspect ratio, crops excess)
    Exact,     // Resize to exact dimensions (ignores aspect ratio)
    Thumbnail, // Create thumbnail (fast, maintains aspect ratio)
}

impl ResizeType {
    fn from_string(s: &str) -> Result<Self, Error> {
        match s.to_lowercase().as_str() {
            "fit" => Ok(ResizeType::Fit),
            "fill" => Ok(ResizeType::Fill),
            "exact" => Ok(ResizeType::Exact),
            "thumbnail" => Ok(ResizeType::Thumbnail),
            _ => Err(Error::Atom("invalid_resize_type")),
        }
    }
}

mod atoms {
    rustler::atoms! {
        ok,
        error,
        invalid_input,
        decode_error,
        encode_error,
        invalid_resize_type,
    }
}

// Helper functions for different resize types
fn resize_fit(img: DynamicImage, width: u32, height: u32) -> DynamicImage {
    img.resize(width, height, FilterType::Lanczos3)
}

fn resize_fill(img: DynamicImage, width: u32, height: u32) -> DynamicImage {
    img.resize_to_fill(width, height, FilterType::Lanczos3)
}

fn resize_exact(img: DynamicImage, width: u32, height: u32) -> DynamicImage {
    img.resize_exact(width, height, FilterType::Lanczos3)
}

fn resize_thumbnail(img: DynamicImage, width: u32, height: u32) -> DynamicImage {
    img.thumbnail(width, height)
}

fn apply_resize(
    img: DynamicImage,
    width: u32,
    height: u32,
    resize_type: ResizeType,
) -> DynamicImage {
    match resize_type {
        ResizeType::Fit => resize_fit(img, width, height),
        ResizeType::Fill => resize_fill(img, width, height),
        ResizeType::Exact => resize_exact(img, width, height),
        ResizeType::Thumbnail => resize_thumbnail(img, width, height),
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

    // Apply fit resize (maintains aspect ratio)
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
fn resize_image_with_type<'a>(
    env: Env<'a>,
    image_data: ImageBinary<'a>,
    width: u32,
    height: u32,
    format: String,
    resize_type: String,
) -> NifResult<'a> {
    // Decode the image
    let img = ImageReader::new(Cursor::new(&*image_data))
        .with_guessed_format()
        .map_err(|_| Error::Atom("invalid_input"))?
        .decode()
        .map_err(|_| Error::Atom("decode_error"))?;

    // Parse resize type
    let resize_type = ResizeType::from_string(&resize_type)?;

    // Apply resize based on type
    let resized = apply_resize(img, width, height, resize_type);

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

    // Apply fit resize (maintains aspect ratio)
    let resized = img.resize(width, height, FilterType::Lanczos3);

    // Save to file
    resized
        .save(&output_path)
        .map_err(|_| Error::Atom("encode_error"))?;

    Ok(atoms::ok())
}

#[rustler::nif(schedule = "DirtyCpu")]
fn resize_file_with_type(
    input_path: String,
    output_path: String,
    width: u32,
    height: u32,
    resize_type: String,
) -> Result<rustler::Atom, Error> {
    // Load image from file
    let img = ImageReader::open(&input_path)
        .map_err(|_| Error::Atom("invalid_input"))?
        .with_guessed_format()
        .map_err(|_| Error::Atom("invalid_input"))?
        .decode()
        .map_err(|_| Error::Atom("decode_error"))?;

    // Parse resize type
    let resize_type = ResizeType::from_string(&resize_type)?;

    // Apply resize based on type
    let resized = apply_resize(img, width, height, resize_type);

    // Save to file
    resized
        .save(&output_path)
        .map_err(|_| Error::Atom("encode_error"))?;

    Ok(atoms::ok())
}

#[rustler::nif(schedule = "DirtyCpu")]
fn create_thumbnail<'a>(env: Env<'a>, image_data: ImageBinary<'a>, size: u32) -> NifResult<'a> {
    // Decode the image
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
