defmodule ExImageResizer.MixProject do
  use Mix.Project

  def project do
    [
      app: :ex_image_resizer,
      version: "0.1.0",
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
          include_executables_for: [:unix],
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
      {:rustler, "~> 0.37.1"},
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
          # On Windows, copy the .bat file and create copies for each command
          bat_source = Path.join(source_dir, "cli.bat")

          if File.exists?(bat_source) do
            File.cp!(bat_source, Path.join(commands_dir, "cli.bat"))

            ["info", "resize", "thumbnail"]
            |> Enum.each(fn cmd ->
              File.cp!(bat_source, Path.join(commands_dir, "#{cmd}.bat"))
            end)
          end

          # Also copy the shell script in case it's needed
          File.cp_r!(source_dir, commands_dir)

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
    bin_script = release.path |> Path.join("bin") |> Path.join(to_string(release.name))

    if File.exists?(bin_script) do
      content = File.read!(bin_script)

      case :os.type() do
        {:win32, _} ->
          # On Windows, the binary is a .bat file - modify it differently
          # Look for the default case in the batch file
          pattern = ~r/(:default|goto :eof)/i

          custom_check =
            "REM Check for custom commands in priv/commands\n" <>
              "set \"COMMANDS_DIR=%RELEASE_ROOT%\\lib\\%RELEASE_NAME%-%RELEASE_VSN%\\priv\\commands\"\n" <>
              "if exist \"%COMMANDS_DIR%\\%1.bat\" (\n" <>
              "  set \"CMD_NAME=%1\"\n" <>
              "  shift\n" <>
              "  call \"%COMMANDS_DIR%\\%CMD_NAME%.bat\" %*\n" <>
              "  exit /b %ERRORLEVEL%\n" <>
              ")\n" <>
              "goto :eof"

          if String.match?(content, pattern) do
            new_content = String.replace(content, pattern, custom_check, global: false)
            File.write!(bin_script, new_content)
          end

        _ ->
          # On Unix, modify the shell script
          custom_check =
            "  *)\n    # Check for custom commands in priv/commands\n    COMMANDS_DIR=\"$RELEASE_ROOT/lib/$RELEASE_NAME-$RELEASE_VSN/priv/commands\"\n    if [ -f \"$COMMANDS_DIR/$1\" ]; then\n      CMD_NAME=\"$1\"\n      shift\n      exec \"$COMMANDS_DIR/$CMD_NAME\" \"$@\"\n    fi\n    \n    echo \"Usage:"

          pattern = ~r/(  \*\))\s+echo "Usage:/
          replacement = custom_check

          new_content = String.replace(content, pattern, replacement)

          File.write!(bin_script, new_content)
          File.chmod!(bin_script, 0o755)
      end
    end

    release
  end
end
