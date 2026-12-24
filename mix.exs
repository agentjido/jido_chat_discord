defmodule Jido.Chat.Discord.MixProject do
  use Mix.Project

  @version "1.1.0"
  # Jido Chat V3 before 257bb1b, which moved this adapter into jido_chat itself.
  @jido_chat_ref "c0e1cf36e3ae3ca205427f8aa992951458915425"
  @source_url "https://github.com/agentjido/jido_chat_discord"
  @description "Discord adapter package for Jido.Chat"

  def project do
    [
      app: :jido_chat_discord,
      version: @version,
      elixir: "~> 1.18",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      aliases: aliases(),
      name: "Jido Chat Discord",
      description: @description,
      source_url: @source_url,
      homepage_url: @source_url,
      package: package(),
      docs: docs(),
      test_coverage: [
        tool: ExCoveralls,
        summary: [threshold: 90],
        export: "cov"
      ],
      dialyzer: [
        plt_local_path: "priv/plts/project.plt",
        plt_core_path: "priv/plts/core.plt",
        plt_add_apps: [:mix, :jido, :ex_unit]
      ]
    ]
  end

  def cli do
    [
      preferred_envs: [
        quality: :test,
        q: :test,
        cover: :test,
        coveralls: :test,
        "coveralls.github": :test,
        "coveralls.json": :test,
        "coveralls.html": :test,
        "test.contracts": :test,
        "covenant.check": :test
      ]
    ]
  end

  def application do
    [
      extra_applications: [:logger]
    ]
  end

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  # Plumbline requires Elixir 1.20. Keep it in the lock on older versions.
  defp plumbline_envs do
    if Version.match?(System.version(), "~> 1.20"), do: [:dev, :test], else: []
  end

  # Set JIDO_CHAT_PATH to develop against a local Jido Chat checkout.
  defp chat_dependency do
    case {Mix.env(), System.get_env("JIDO_CHAT_PATH")} do
      {env, path} when env in [:dev, :test] and is_binary(path) and path != "" ->
        {:jido_chat, path: Path.expand(path, __DIR__), override: true}

      {env, _path} when env in [:dev, :test] ->
        {:jido_chat, github: "agentjido/jido_chat", ref: @jido_chat_ref, override: true}

      _ ->
        {:jido_chat, "~> 3.0.0-dev"}
    end
  end

  defp deps do
    [
      # Runtime dependencies
      {:jason, "~> 1.4"},
      chat_dependency(),
      # The pinned core asks for mdex ~> 0.14.2; later V3 cores take the patched 0.15 line.
      {:mdex, "~> 0.15.0", only: [:dev, :test], override: true},
      {:mint, "~> 1.8"},
      {:mint_web_socket, "~> 1.0.6"},
      {:req, "~> 0.6"},

      # Development and test dependencies
      {:covenant, "~> 0.2.0", only: [:dev, :test], runtime: false},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false},
      {:doctor, "~> 0.21", only: [:dev, :test], runtime: false},
      {:dotenvy, "~> 1.2"},
      {:ex_doc, "~> 0.40.4", only: :dev, runtime: false},
      {:excoveralls, "~> 0.18", only: [:dev, :test]},
      {:git_hooks, "~> 0.8", only: [:dev, :test], runtime: false},
      {:git_ops, "~> 2.9", only: :dev, runtime: false},
      {:plumbline, "1.0.0-rc.1", only: plumbline_envs(), runtime: false}
    ]
  end

  defp aliases do
    [
      setup: ["deps.get"],
      "test.contracts": ["covenant.check"],
      install_hooks: ["git_hooks.install"],
      q: ["quality"],
      cover: ["coveralls"],
      quality: [
        "format --check-formatted",
        "compile --warnings-as-errors",
        "credo --min-priority higher",
        "dialyzer",
        "doctor --raise"
      ]
    ]
  end

  defp package do
    [
      files: ["lib", "guides", "mix.exs", "README.md", "LICENSE", "usage-rules.md"],
      maintainers: ["Mike Hostetler"],
      licenses: ["Apache-2.0"],
      links: %{
        "Discord" => "https://jido.run/discord",
        "Documentation" => "https://hexdocs.pm/jido_chat_discord",
        "GitHub" => @source_url,
        "Website" => "https://jido.run"
      }
    ]
  end

  defp docs do
    [
      main: "readme",
      source_ref: "v#{@version}",
      source_url: @source_url,
      extras: [
        "README.md",
        "CONTRIBUTING.md",
        "guides/operation-matrix.md"
      ],
      groups_for_extras: [
        Guides: ["guides/operation-matrix.md"]
      ],
      groups_for_modules: [
        Core: [
          Jido.Chat.Discord,
          Jido.Chat.Discord.Adapter,
          Jido.Chat.Discord.Source,
          Jido.Chat.Discord.Webhook,
          Jido.Chat.Discord.Interaction
        ],
        Actions: [
          ~r/^Jido\.Chat\.Discord\.(RespondInteraction|SendRichMessage|StartMessageThread)/
        ],
        Signals: [
          ~r/^Jido\.Chat\.Discord\.Signal\./
        ],
        Transport: [
          Jido.Chat.Discord.Transport,
          Jido.Chat.Discord.Transport.REST
        ]
      ]
    ]
  end
end
