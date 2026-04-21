import Config

# Standalone release: use precompiled NIFs once checksum-Elixir.ExImageResizer.exs lists all targets.
config :rustler_precompiled, :force_build, ex_image_resizer: true
