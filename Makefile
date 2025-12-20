.PHONY: help setup compile test test-cover clean release release-prod dialyzer format check-libvips

# Default target
help:
	@echo "Available targets:"
	@echo "  make setup          - Install dependencies and compile"
	@echo "  make compile        - Compile the project (includes Rust NIFs)"
	@echo "  make test           - Run tests"
	@echo "  make test-cover     - Run tests with coverage"
	@echo "  make release        - Create development release"
	@echo "  make release-prod   - Create production release"
	@echo "  make clean          - Clean build artifacts"
	@echo "  make dialyzer       - Run Dialyzer type checking"
	@echo "  make format         - Format code with mix format"
	@echo "  make check-libvips  - Check if libvips is installed"

# Setup: install dependencies and compile
setup:
	mix deps.get
	mix compile

# Compile the project
compile:
	mix compile

# Run tests
test:
	mix test

# Run tests with coverage
test-cover:
	mix test --cover

# Create development release
release:
	mix deps.get
	mix compile
	mix release

# Create production release
release-prod:
	MIX_ENV=prod mix deps.get --only prod
	MIX_ENV=prod mix compile
	MIX_ENV=prod mix release

# Clean build artifacts
clean:
	mix clean
	rm -rf _build
	rm -rf deps
	cd native/image_resizer && cargo clean || true

# Run Dialyzer
dialyzer:
	mix dialyzer

# Format code
format:
	mix format

# Check if libvips is installed
check-libvips:
	@echo "Checking for libvips installation..."
	@if command -v vips >/dev/null 2>&1; then \
		echo "✓ vips command found:"; \
		vips --version 2>/dev/null || echo "  (version command not available)"; \
	elif pkg-config --exists vips >/dev/null 2>&1; then \
		echo "✓ libvips found via pkg-config:"; \
		pkg-config --modversion vips; \
	elif [ -f /usr/local/lib/libvips.so ] || [ -f /usr/lib/libvips.so ] || [ -f /opt/homebrew/lib/libvips.dylib ] || [ -f /usr/local/lib/libvips.dylib ]; then \
		echo "✓ libvips library files found"; \
		find /usr/local/lib /usr/lib /opt/homebrew/lib -name "*vips*" 2>/dev/null | head -3; \
	else \
		echo "✗ libvips not found"; \
		echo ""; \
		echo "Installation instructions:"; \
		echo "  macOS:   brew install vips"; \
		echo "  Ubuntu:  sudo apt-get install libvips-dev"; \
		echo "  Fedora:  sudo dnf install vips-devel"; \
		echo "  Arch:    sudo pacman -S libvips"; \
		exit 1; \
	fi
