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
      File.cp_r!(source_dir, commands_dir)
      # Ensure scripts are executable and recreate symlinks
      for file <- Path.wildcard(Path.join(commands_dir, "*")) do
        if File.regular?(file) do
          File.chmod!(file, 0o755)
        end
      end

      # Recreate symlinks/copies if they were lost during copy
      # On Windows, copy the file instead of creating symlinks (symlinks can cause issues with Compress-Archive)
      cli_path = Path.join(commands_dir, "cli")

      ["info", "resize", "thumbnail"]
      |> Enum.each(fn cmd ->
        cmd_path = Path.join(commands_dir, cmd)

        unless File.exists?(cmd_path) do
          case :os.type() do
            {:win32, _} ->
              # On Windows, copy the file instead of symlinking
              File.cp!(cli_path, cmd_path)

            _ ->
              # On Unix, use symlinks
              File.ln_s("cli", cmd_path)
          end
        end
      end)
    end

    # Modify the release binary to check for custom commands
    bin_script = release.path |> Path.join("bin") |> Path.join(to_string(release.name))

    if File.exists?(bin_script) do
      content = File.read!(bin_script)

      # Inject custom command check before the default case
      # Insert the check right after the *) case label
      custom_check =
        "  *)\n    # Check for custom commands in priv/commands\n    COMMANDS_DIR=\"$RELEASE_ROOT/lib/$RELEASE_NAME-$RELEASE_VSN/priv/commands\"\n    if [ -f \"$COMMANDS_DIR/$1\" ]; then\n      CMD_NAME=\"$1\"\n      shift\n      exec \"$COMMANDS_DIR/$CMD_NAME\" \"$@\"\n    fi\n    \n    echo \"Usage:"

      pattern = ~r/(  \*\))\s+echo "Usage:/
      replacement = custom_check

      new_content = String.replace(content, pattern, replacement)

      File.write!(bin_script, new_content)
      File.chmod!(bin_script, 0o755)
    end

    release
  end
end
