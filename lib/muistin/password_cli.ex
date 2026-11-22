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
    # No-op when the app is already running (e.g. from a Mix task), starts
    # it when called via `eval` in a release, which boots a non-started system.
    Application.ensure_all_started(:muistin)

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

  defp prompt_password(prompt) do
    :io.setopts(echo: false)
    password = IO.gets(prompt) |> String.trim()
    :io.setopts(echo: true)
    IO.puts("")
    password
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
