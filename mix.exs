defmodule ExImageResizer.MixProject do
  use Mix.Project

  def project do
    [
      app: :ex_image_resizer,
      version: "0.1.0",
      elixir: "~> 1.18",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      aliases: aliases(),
      dialyzer: [
        plt_file: {:no_warn, "priv/plts/dialyzer.plt"},
        plt_add_apps: [:mix],
        ignore_warnings: "dialyzer.ignore-warnings"
      ]
    ]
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
end
