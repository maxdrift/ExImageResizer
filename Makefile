.PHONY: help setup compile test test-cover clean release release-prod dialyzer format check-libvips retag-latest retag-main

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
	@echo ""
	@echo "Tags / GitHub releases (requires gh CLI):"
	@echo "  make retag-latest     - Drop newest v* tag + release, recreate at HEAD, push"
	@echo "  make retag-main       - Same but tag points at origin/main tip"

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

# Most recently created tag matching v* (see git-for-each-ref creatordate).
retag-latest:
	@command -v gh >/dev/null || { echo "gh (GitHub CLI) is required." >&2; exit 1; }; \
	tag=$$(git for-each-ref --sort=-creatordate --format '%(refname:short)' 'refs/tags/v*' | head -1); \
	if [ -z "$$tag" ]; then echo 'No tags matching v* found.' >&2; exit 1; fi; \
	echo "Retagging $$tag at $$(git rev-parse --short HEAD)..."; \
	git tag -d "$$tag" 2>/dev/null || true; \
	if ! gh release delete "$$tag" --yes --cleanup-tag 2>/dev/null; then \
	  git push origin ":refs/tags/$$tag" || true; \
	fi; \
	ver=$${tag#v}; \
	git tag -a "$$tag" -m "Version $$ver"; \
	git push origin "$$tag"
