#!/bin/sh

# Standalone CLI wrapper for ExImageResizer release
# Copy this script to the release directory for easy access
# Usage: ./ex_image_resizer_cli.sh resize input.jpg output.jpg --width 800 --height 600

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# Try to find the release bin directory
if [ -f "$SCRIPT_DIR/bin/ex_image_resizer" ]; then
  RELEASE_BIN="$SCRIPT_DIR/bin/ex_image_resizer"
elif [ -f "$SCRIPT_DIR/../bin/ex_image_resizer" ]; then
  RELEASE_BIN="$SCRIPT_DIR/../bin/ex_image_resizer"
else
  echo "Error: Could not find ex_image_resizer binary" >&2
  echo "Please run this script from the release directory" >&2
  exit 1
fi

# Convert shell arguments to Elixir list format with proper escaping
build_args() {
  printf "["
  first=1
  for arg in "$@"; do
    [ $first -eq 0 ] && printf ", "
    first=0
    # Escape single quotes by replacing ' with '\''
    escaped=$(printf '%s' "$arg" | sed "s/'/'\"'\"'/g")
    printf "'%s'" "$escaped"
  done
  printf "]"
}

ARGS=$(build_args "$@")

# Execute the CLI using eval
exec "$RELEASE_BIN" eval "ExImageResizer.CLI.main($ARGS)"
