import Config

# Only in tests, remove the complexity from the password hashing algorithm
config :bcrypt_elixir, :log_rounds, 1

# Configure your database
#
# The MIX_TEST_PARTITION environment variable can be used
# to provide built-in test partitioning in CI environment.
# Run `mix help test` for more information.
config :muistin, Muistin.Repo,
  database: System.get_env("DATABASE_PATH") || "data/muistin_test.db",
  pool_size: 5,
  pool: Ecto.Adapters.SQL.Sandbox

config :muistin, MuistinWeb.Endpoint,
  http: [ip: {0, 0, 0, 0}, port: 4002],
  secret_key_base: "ji2kLbtMTaBD9pykgYCuiWZAZOR/0adSD/91v1uiattJykxWmRQPPNNOhIxEtBlV",
  server: true,
  check_origin: false

# Print only warnings and errors during test
config :logger, level: :warning

# Initialize plugs at runtime for faster test compilation
config :phoenix, :plug_init_mode, :runtime

# Enable helpful, but potentially expensive runtime checks
config :phoenix_live_view,
  enable_expensive_runtime_checks: true

# Sort query params output of verified routes for robust url comparisons
config :phoenix,
  sort_verified_routes_query_params: true
