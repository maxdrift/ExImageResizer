defmodule ExImageResizer.MixProject do
  use Mix.Project

  def project do
    [
      app: :ex_image_resizer,
      version: "0.2.0",
      elixir: "~> 1.18",
      start_permanent: Mix.env() == :prod,
      escript: escript(),
      deps: deps(),
      aliases: aliases(),
      dialyzer: [
        plt_file: {:no_warn, "priv/plts/dialyzer.plt"},
        plt_add_apps: [:mix],
        ignore_warnings: "dialyzer.ignore-warnings"
      ],
      releases: [
        ex_image_resizer: [
          include_erts: true,
          include_executables_for: [:unix, :windows],
          steps: [:assemble, &copy_commands/1]
        ]
      ]
    ]
  end

  defp escript do
    [main_module: ExImageResizer.CLI]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      extra_applications: [:logger]
    ]
  end

  # Run "mix help deps" to learn about dependencies.
  defp deps do
    [
      {:rustler, "~> 0.37", optional: true},
      {:rustler_precompiled, "~> 0.8"},
      {:jason, "~> 1.4"},
      {:dialyxir, "~> 1.4", only: [:dev], runtime: false}
    ]
  end

  # Add helpful aliases for development
  defp aliases do
    [
      "dialyzer.check": "dialyzer --format short",
      "dialyzer.plt": "dialyzer --plt"
    ]
  end

  # Custom step to copy commands and modify release binary to support them
  defp copy_commands(%Mix.Release{} = release) do
    commands_dir =
      release.path
      |> Path.join("lib")
      |> Path.join("#{release.name}-#{release.version}")
      |> Path.join("priv")
      |> Path.join("commands")

    File.mkdir_p!(commands_dir)

    source_dir = "rel/commands"

    if File.exists?(source_dir) do
      case :os.type() do
        {:win32, _} ->
          # On Windows, the release binary is often still a shell script (not .bat)
          # So we copy the shell script and create copies/symlinks like Unix
          # But also copy .bat files if they exist for direct Windows usage
          File.cp_r!(source_dir, commands_dir)

          # Ensure scripts are executable (works in Git Bash/WSL on Windows)
          for file <- Path.wildcard(Path.join(commands_dir, "*")) do
            if File.regular?(file) and not String.ends_with?(file, ".bat") do
              File.chmod!(file, 0o755)
            end
          end

          # Create copies of cli for each command (Windows doesn't support symlinks well)
          cli_path = Path.join(commands_dir, "cli")

          if File.exists?(cli_path) do
            ["info", "resize", "thumbnail"]
            |> Enum.each(fn cmd ->
              cmd_path = Path.join(commands_dir, cmd)

              unless File.exists?(cmd_path) do
                File.cp!(cli_path, cmd_path)
              end
            end)
          end

          # Also copy .bat files if they exist (for direct Windows CMD usage)
          bat_source = Path.join(source_dir, "cli.bat")

          if File.exists?(bat_source) do
            File.cp!(bat_source, Path.join(commands_dir, "cli.bat"))

            ["info", "resize", "thumbnail"]
            |> Enum.each(fn cmd ->
              File.cp!(bat_source, Path.join(commands_dir, "#{cmd}.bat"))
            end)
          end

        _ ->
          # On Unix, copy shell scripts and create symlinks
          File.cp_r!(source_dir, commands_dir)
          # Ensure scripts are executable
          for file <- Path.wildcard(Path.join(commands_dir, "*")) do
            if File.regular?(file) do
              File.chmod!(file, 0o755)
            end
          end

          # Recreate symlinks if they were lost during copy
          ["info", "resize", "thumbnail"]
          |> Enum.each(fn cmd ->
            cmd_path = Path.join(commands_dir, cmd)

            unless File.exists?(cmd_path) do
              File.ln_s("cli", cmd_path)
            end
          end)
      end
    end

    # Modify the release binary to check for custom commands
    # On Windows, the binary will be a .bat file when include_executables_for includes :windows
    bin_script = release.path |> Path.join("bin") |> Path.join(to_string(release.name))
    bin_script_bat = "#{bin_script}.bat"

    # Check which file exists (Windows will have .bat, Unix will have the script)
    script_to_modify =
      cond do
        File.exists?(bin_script_bat) -> bin_script_bat
        File.exists?(bin_script) -> bin_script
        true -> nil
      end

    if script_to_modify do
      content = File.read!(script_to_modify)

      # Check if it's a batch file or shell script
      is_batch_file = String.contains?(content, "@echo off") or String.contains?(content, "REM")

      if is_batch_file do
        # It's a Windows batch file - modify it
        # Look for the default case or end of file marker
        # The Windows release binary typically has a :default label or ends with goto :eof
        custom_check =
          "REM Check for custom commands in priv/commands\n" <>
            "set \"COMMANDS_DIR=%RELEASE_ROOT%\\lib\\%RELEASE_NAME%-%RELEASE_VSN%\\priv\\commands\"\n" <>
            "if exist \"%COMMANDS_DIR%\\%1.bat\" (\n" <>
            "  set \"CMD_NAME=%1\"\n" <>
            "  shift\n" <>
            "  call \"%COMMANDS_DIR%\\%CMD_NAME%.bat\" %*\n" <>
            "  exit /b %ERRORLEVEL%\n" <>
            ")\n"

        # Try multiple patterns to find insertion point
        new_content =
          cond do
            String.match?(content, ~r/:default\s*\n/i) ->
              String.replace(content, ~r/(:default\s*\n)/i, custom_check <> "\\1", global: false)

            String.match?(content, ~r/goto :eof\s*$/m) ->
              String.replace(content, ~r/(goto :eof\s*$)/m, custom_check <> "\\1", global: false)

            String.match?(content, ~r/echo.*Usage.*\n/i) ->
              String.replace(content, ~r/(echo.*Usage.*\n)/i, custom_check <> "\\1",
                global: false
              )

            true ->
              content
          end

        if new_content != content do
          File.write!(script_to_modify, new_content)
        end
      else
        # It's a shell script (Unix or Windows with shell) - modify it
        custom_check =
          "  *)\n    # Check for custom commands in priv/commands\n    COMMANDS_DIR=\"$RELEASE_ROOT/lib/$RELEASE_NAME-$RELEASE_VSN/priv/commands\"\n    if [ -f \"$COMMANDS_DIR/$1\" ]; then\n      CMD_NAME=\"$1\"\n      shift\n      exec \"$COMMANDS_DIR/$CMD_NAME\" \"$@\"\n    fi\n    \n    echo \"Usage:"

        pattern = ~r/(  \*\))\s+echo "Usage:/
        replacement = custom_check

        new_content = String.replace(content, pattern, replacement)

        File.write!(script_to_modify, new_content)
        File.chmod!(script_to_modify, 0o755)
      end
    end

    release
  end
end
