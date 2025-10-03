# Dialyzer Configuration for ExImageResizer

This project uses Dialyzer for static type analysis to catch type inconsistencies and potential errors in the Elixir code.

## Setup

Dialyzer is configured in `mix.exs` with the following settings:

- **PLT Location**: `priv/plts/dialyzer.plt`
- **Additional Apps**: `[:mix]` (for Mix tasks)
- **Ignore Warnings**: `dialyzer.ignore-warnings` file

## Usage

### Basic Commands

```bash
# Run Dialyzer analysis
mix dialyzer

# Build/update PLT (run after adding new dependencies)
mix dialyzer --plt

# Run with short format output
mix dialyzer.check

# Run with verbose output
mix dialyzer --format raw
```

### Available Mix Aliases

- `mix dialyzer.check` - Run Dialyzer with short format
- `mix dialyzer.plt` - Build/update the PLT

## Configuration Details

### PLT (Persistent Lookup Table)

The PLT is stored in `priv/plts/dialyzer.plt` and contains type information for:
- Core Erlang/Elixir modules
- Project dependencies (Rustler, etc.)
- Your project modules

### Ignoring Warnings

To ignore specific warnings, add them to `dialyzer.ignore-warnings`:

```
# Example ignored warnings
Guard test is_binary(_) can never succeed
Function some_function/1 has no local return
```

### CI/CD Integration

Add Dialyzer to your CI pipeline:

```yaml
# Example GitHub Actions step
- name: Run Dialyzer
  run: mix dialyzer
```

## Common Dialyzer Warnings

1. **Unreachable Code**: Functions that can never be called
2. **Type Mismatches**: Arguments that don't match expected types
3. **Missing Cases**: Pattern matching that doesn't cover all cases
4. **Guard Failures**: Guards that can never succeed

## Best Practices

1. **Run Regularly**: Include Dialyzer in your development workflow
2. **Fix Issues**: Address warnings rather than ignoring them
3. **Update PLT**: Run `mix dialyzer --plt` after adding dependencies
4. **Review Ignores**: Periodically review ignored warnings

## Troubleshooting

### PLT Issues
```bash
# Clean and rebuild PLT
rm -rf priv/plts/
mix dialyzer --plt
```

### Slow Analysis
- Dialyzer can be slow on large codebases
- Consider using `--format short` for faster feedback
- The PLT is cached, so subsequent runs are faster

### Memory Issues
- Dialyzer can use significant memory
- Consider running on machines with adequate RAM
- Use `--format short` to reduce memory usage
