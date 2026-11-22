defmodule Muistin.PasswordCli do
  @moduledoc false

  alias Muistin.Accounts

  @doc """
  Interactive password change.

  Only the username is given as an argument; the new password is prompted
  interactively and not echoed to the terminal. All existing session tokens
  for the user are invalidated.
  """
  @spec change(String.t()) :: :ok | {:error, String.t()}
  def change(username) when is_binary(username) do
    ensure_repo_started()

    case Accounts.get_user_by_username(username) do
      nil ->
        error("no user found with username #{inspect(username)}")

      user ->
        password = prompt_password("New password: ")
        confirm = prompt_password("Confirm new password: ")

        cond do
          password != confirm ->
            error("passwords do not match")

          true ->
            case Accounts.update_user_password(user, %{password: password}) do
              {:ok, _} ->
                IO.puts("Password changed successfully for #{username}")
                :ok

              {:error, changeset} ->
                error(format_errors(changeset))
            end
        end
    end
  end

  defp error(message) do
    IO.puts(:stderr, "Error: #{message}")
    {:error, message}
  end

  defp ensure_repo_started do
    if Process.whereis(Muistin.Repo) do
      :ok
    else
      Application.load(:muistin)
      {:ok, _} = Application.ensure_all_started(:ecto_sqlite3)
      {:ok, _} = Muistin.Repo.start_link()
      :ok
    end
  end

  defp prompt_password(prompt) do
    tty = disable_echo()
    IO.write(prompt)
    password = IO.gets("") |> String.trim()
    enable_echo(tty)
    IO.puts("")
    password
  end

  defp disable_echo do
    # :io.setopts/1 only reaches the terminal when the VM's tty driver is in
    # use, but when VM is run with -noshell it is not. To help such cases
    # also run stty against the tty device of stdin when there is one.
    :io.setopts(echo: false)

    with {:ok, "/dev/" <> _ = tty} <- File.read_link("/proc/self/fd/0"),
         stty when is_binary(stty) <- System.find_executable("stty"),
         {_, 0} <- System.cmd(stty, ["-F", tty, "-echo"], stderr_to_stdout: true) do
      tty
    else
      _ -> nil
    end
  end

  defp enable_echo(tty) do
    if tty do
      System.cmd("stty", ["-F", tty, "echo"], stderr_to_stdout: true)
    end

    :io.setopts(echo: true)
  end

  defp format_errors(changeset) do
    errors =
      Ecto.Changeset.traverse_errors(changeset, fn {msg, opts} ->
        Enum.reduce(opts, msg, fn {key, value}, acc ->
          String.replace(acc, "%{#{key}}", to_string(value))
        end)
      end)

    errors
    |> Enum.map_join("; ", fn {field, msgs} ->
      "#{field} #{Enum.join(msgs, ", ")}"
    end)
  end
end
