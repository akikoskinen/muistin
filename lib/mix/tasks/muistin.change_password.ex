defmodule Mix.Tasks.Muistin.ChangePassword do
  use Mix.Task

  @shortdoc "Changes a user's password"

  @moduledoc """
  Changes a user's password from the command line.

      $ mix muistin.change_password USERNAME

  The new password is prompted interactively and not echoed to the terminal.
  All existing session tokens for the user are invalidated.
  """

  @impl Mix.Task
  def run(args) do
    {opts, argv, _} =
      OptionParser.parse(args, strict: [help: :boolean], aliases: [h: :help])

    if opts[:help] || argv == [] do
      Mix.Task.run("help", ["muistin.change_password"])
      System.halt(0)
    end

    [username | _] = argv

    Mix.Task.run("app.start")

    case Muistin.PasswordCli.change(username) do
      :ok ->
        :ok

      {:error, _message} ->
        # The error message is already printed by PasswordCli.
        System.halt(1)
    end
  end
end
