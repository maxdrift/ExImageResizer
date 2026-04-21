// native/image_resizer/src/lib.rs
use exif::{Exif, Field, Reader, Tag, Value};
use image::{imageops::FilterType, DynamicImage, ImageFormat, ImageReader};
use rustler::{Binary, Env, Error, NewBinary};
use serde_json::{json, Map as JsonMap, Value as JsonValue};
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
        no_exif,
    }
}

fn field_display_string(field: &Field, exif: &Exif) -> String {
    field.display_value().with_unit(exif).to_string()
}

fn dms_rationals_to_degrees(parts: &[exif::Rational]) -> Option<f64> {
    if parts.len() < 3 {
        return None;
    }
    let d = parts[0].to_f64();
    let m = parts[1].to_f64();
    let s = parts[2].to_f64();
    Some(d + m / 60.0 + s / 3600.0)
}

fn gps_ref_char(field: Option<&Field>) -> Option<char> {
    let f = field?;
    match &f.value {
        Value::Ascii(parts) if !parts.is_empty() && !parts[0].is_empty() => {
            Some(parts[0][0] as char)
        }
        _ => None,
    }
}

/// Returns (latitude, longitude) in decimal degrees when parseable.
fn parse_gps_decimal(exif: &Exif) -> Option<(f64, f64)> {
    let lat_field = exif.fields().find(|f| f.tag == Tag::GPSLatitude)?;
    let ifd = lat_field.ifd_num;
    let lat_deg = match &lat_field.value {
        Value::Rational(parts) => dms_rationals_to_degrees(parts)?,
        _ => return None,
    };
    let lon_field = exif.get_field(Tag::GPSLongitude, ifd)?;
    let lon_deg = match &lon_field.value {
        Value::Rational(parts) => dms_rationals_to_degrees(parts)?,
        _ => return None,
    };
    let lat_ref = gps_ref_char(exif.get_field(Tag::GPSLatitudeRef, ifd)).unwrap_or('N');
    let lon_ref = gps_ref_char(exif.get_field(Tag::GPSLongitudeRef, ifd)).unwrap_or('E');
    let mut lat = lat_deg;
    let mut lon = lon_deg;
    if lat_ref == 'S' {
        lat = -lat;
    }
    if lon_ref == 'W' {
        lon = -lon;
    }
    Some((lat, lon))
}

fn exif_to_json(exif: &Exif) -> JsonValue {
    let mut root = JsonMap::new();
    let mut gps = JsonMap::new();

    for field in exif.fields() {
        let key = format!("{}", field.tag);
        let s = field_display_string(field, exif);
        let val = JsonValue::String(s);
        if key.starts_with("GPS") {
            gps.insert(key, val);
        } else {
            root.insert(key, val);
        }
    }

    if let Some((lat, lon)) = parse_gps_decimal(exif) {
        gps.insert("latitude".to_string(), json!(lat));
        gps.insert("longitude".to_string(), json!(lon));
    }

    if let Some(alt_field) = exif.fields().find(|f| f.tag == Tag::GPSAltitude) {
        if let Value::Rational(parts) = &alt_field.value {
            if let Some(r) = parts.first() {
                let mut meters = r.to_f64();
                if let Some(ref_field) = exif.get_field(Tag::GPSAltitudeRef, alt_field.ifd_num) {
                    if let Value::Byte(b) = &ref_field.value {
                        if b.first() == Some(&1) {
                            meters = -meters;
                        }
                    }
                }
                gps.insert("altitude".to_string(), json!(meters));
            }
        }
    }

    if !gps.is_empty() {
        root.insert("gps".to_string(), JsonValue::Object(gps));
    }

    JsonValue::Object(root)
}

#[rustler::nif(schedule = "DirtyCpu")]
fn extract_exif_json<'a>(env: Env<'a>, image_data: ImageBinary<'a>) -> Result<(rustler::Atom, Binary<'a>), Error> {
    let mut cursor = Cursor::new(&*image_data);
    let exif = match Reader::new().read_from_container(&mut cursor) {
        Ok(e) => e,
        Err(_) => return Err(Error::Atom("no_exif")),
    };

    let json_val = exif_to_json(&exif);
    let json_string = serde_json::to_string(&json_val).map_err(|_| Error::Atom("encode_error"))?;

    let mut binary = NewBinary::new(env, json_string.len());
    binary.as_mut_slice().copy_from_slice(json_string.as_bytes());
    Ok((atoms::ok(), binary.into()))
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
