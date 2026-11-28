defmodule MuistinWeb.HomeLive do
  use MuistinWeb, :live_view
  import MuistinWeb.Layouts

  alias Muistin.Accounts
  alias Muistin.Entries
  alias Muistin.Entries.Entry

  @impl true
  def mount(_params, session, socket) do
    socket =
      socket
      |> Phoenix.Component.assign_new(:current_scope, fn ->
        {user, _} =
          if user_token = session["user_token"] do
            Accounts.get_user_by_session_token(user_token)
          end || {nil, nil}

        Accounts.Scope.for_user(user)
      end)

    if socket.assigns.current_scope && socket.assigns.current_scope.user do
      entries = Entries.list_entries(socket.assigns.current_scope.user.id)
      {:ok, assign(socket, entries: entries, form: nil)}
    else
      {:ok, assign(socket, entries: [], form: nil)}
    end
  end

  @impl true
  def handle_params(params, _url, socket) do
    form =
      if socket.assigns.current_scope && socket.assigns.current_scope.user do
        form_from_params(params, socket.assigns.entries, socket.assigns.current_scope.user.id)
      else
        nil
      end

    {:noreply, assign(socket, form: form)}
  end

  @impl true
  def handle_event("new_entry", _params, socket) do
    {:noreply, push_patch(socket, to: entry_url(:new))}
  end

  @impl true
  def handle_event("new_entry_date", %{"date" => date, "timezone" => timezone}, socket) do
    target_date = Date.from_iso8601!(date)

    if existing = Enum.find(socket.assigns.entries, &(&1.entry_date == target_date)) do
      form = to_form(Entry.changeset(existing, %{}), as: "entry")
      {:noreply, socket |> assign(form: form) |> push_patch(to: entry_url(existing))}
    else
      form =
        socket.assigns.current_scope.user.id
        |> new_entry_changeset(date, timezone)
        |> to_form(as: "entry")

      {:noreply,
       socket |> assign(form: form) |> push_patch(to: entry_url({:new, date, timezone}))}
    end
  end

  @impl true
  def handle_event(
        "update_date",
        %{"entry" => entry_params},
        %{
          assigns: %{form: %Phoenix.HTML.Form{} = form}
        } = socket
      ) do
    changeset = form.source
    target_date = Date.from_iso8601!(entry_params["entry_date"])
    current_id = changeset.data.id

    cond do
      existing =
          Enum.find(
            socket.assigns.entries,
            &(&1.entry_date == target_date && &1.id != current_id)
          ) ->
        {:noreply,
         socket
         |> assign(form: to_form(Entry.changeset(existing, %{}), as: "entry"))
         |> push_patch(to: entry_url(existing))}

      true ->
        timezone = Ecto.Changeset.get_field(changeset, :timezone)

        new_changeset =
          %Entry{user_id: socket.assigns.current_scope.user.id}
          |> Entry.changeset(%{
            entry_date: entry_params["entry_date"],
            timezone: timezone
          })

        {:noreply,
         socket
         |> assign(form: to_form(new_changeset, as: "entry"))
         |> push_patch(to: entry_url({:new, entry_params["entry_date"], timezone}))}
    end
  end

  @impl true
  def handle_event("select_entry", %{"id" => id}, socket) do
    {:noreply, push_patch(socket, to: entry_url(String.to_integer(id)))}
  end

  @impl true
  def handle_event(
        "validate",
        %{"entry" => entry_params},
        %{
          assigns: %{form: %Phoenix.HTML.Form{} = form}
        } = socket
      ) do
    update_form(socket, Entry.changeset(form.source.data, entry_params))
  end

  def handle_event("validate", _params, socket) do
    {:noreply, socket}
  end

  @impl true
  def handle_event(
        "save",
        %{"entry" => entry_params},
        %{
          assigns: %{form: %Phoenix.HTML.Form{} = form}
        } = socket
      ) do
    user = socket.assigns.current_scope.user
    changeset = Entry.changeset(form.source.data, entry_params)

    result =
      if changeset.data.id do
        Muistin.Repo.update(changeset)
      else
        Muistin.Repo.insert(changeset)
      end

    case result do
      {:ok, _} ->
        entries = Entries.list_entries(user.id)
        {:noreply, socket |> assign(entries: entries) |> push_patch(to: "/")}

      {:error, changeset} ->
        {:noreply, assign(socket, form: to_form(changeset, as: "entry"))}
    end
  end

  def handle_event("save", _params, socket) do
    {:noreply, socket}
  end

  @impl true
  def handle_event("close_modal", _params, socket) do
    {:noreply, push_patch(socket, to: "/")}
  end

  defp new_entry_changeset(user_id, date, timezone) do
    %Entry{user_id: user_id}
    |> Entry.changeset(%{entry_date: date, timezone: timezone})
  end

  defp entry_url(:new), do: "/?entry=new"

  defp entry_url({:new, date, timezone}) do
    "/?entry=new&date=#{date}&timezone=#{URI.encode_www_form(timezone)}"
  end

  defp entry_url(%Entry{} = entry), do: "/?entry=#{entry.id}"
  defp entry_url(id) when is_integer(id), do: "/?entry=#{id}"

  defp form_from_params(
         %{"entry" => "new", "date" => date, "timezone" => timezone},
         entries,
         user_id
       ) do
    case Date.from_iso8601(date) do
      {:ok, target_date} ->
        if existing = Enum.find(entries, &(&1.entry_date == target_date)) do
          to_form(Entry.changeset(existing, %{}), as: "entry")
        else
          user_id |> new_entry_changeset(date, timezone) |> to_form(as: "entry")
        end

      _ ->
        :new
    end
  end

  defp form_from_params(%{"entry" => "new"}, _entries, _user_id), do: :new

  defp form_from_params(%{"entry" => id}, entries, _user_id) do
    case Integer.parse(id) do
      {int, ""} ->
        case Enum.find(entries, &(&1.id == int)) do
          nil -> nil
          entry -> to_form(Entry.changeset(entry, %{}), as: "entry")
        end

      _ ->
        nil
    end
  end

  defp form_from_params(_params, _entries, _user_id), do: nil

  defp update_form(socket, changeset) do
    {:noreply, assign(socket, form: to_form(changeset, as: "entry"))}
  end

  defp new_entry?(:new), do: true
  defp new_entry?(%Phoenix.HTML.Form{} = form), do: is_nil(form.source.data.id)

  defp editing?(:new), do: false
  defp editing?(%Phoenix.HTML.Form{} = form), do: not is_nil(form.source.data.id)

  @impl true
  def render(assigns) do
    ~H"""
    <.app flash={@flash} current_scope={@current_scope}>
      <%= if @current_scope && @current_scope.user do %>
        <div class="max-w-5xl mx-auto">
          <div class="flex justify-between items-center mb-6">
            <h1 class="text-2xl font-bold">{gettext("Your Entries")}</h1>

            <button
              phx-click="new_entry"
              class="px-4 py-2 bg-blue-600 text-white rounded-md hover:bg-blue-700"
            >
              {gettext("New Entry")}
            </button>
          </div>

          <div class="space-y-4">
            <%= for entry <- @entries do %>
              <div
                class="p-4 border border-gray-200 rounded-lg cursor-pointer hover:bg-gray-50"
                phx-click="select_entry"
                phx-value-id={entry.id}
              >
                <div class="font-medium text-gray-500">
                  {entry.entry_date}
                  <span class="text-sm ml-2">{entry.timezone}</span>
                </div>
                <div class="mt-2 whitespace-pre-wrap">
                  {entry.content}
                </div>
              </div>
            <% end %>

            <%= if length(@entries) == 0 do %>
              <p class="text-gray-500 text-center py-8">
                {gettext("No entries yet. Create your first one!")}
              </p>
            <% end %>
          </div>
        </div>

        <%= if @form do %>
          <div class="fixed inset-0 bg-black/50 flex items-center justify-center z-50 p-4 overflow-y-auto">
            <div
              class="bg-white rounded-lg shadow-xl w-full max-w-5xl max-h-[calc(100vh-2rem)] overflow-y-auto p-6 relative"
              id="entry-modal"
              phx-hook=".NewEntryHook"
              data-new-entry={to_string(new_entry?(@form))}
            >
              <button
                class="absolute top-4 right-4 text-gray-400 hover:text-gray-600"
                phx-click="close_modal"
                aria-label="Close"
              >
                <.icon name="hero-x-mark" class="w-6 h-6" />
              </button>

              <h2 class="text-xl font-bold mb-4">
                <%= if editing?(@form) do %>
                  {gettext("Edit Entry")}
                <% else %>
                  {gettext("New Entry")}
                <% end %>
              </h2>

              <%= if is_struct(@form, Phoenix.HTML.Form) do %>
                <.form
                  for={@form}
                  id="entry_form"
                  phx-change="validate"
                  phx-submit="save"
                  class="space-y-4"
                >
                  <.input
                    field={@form[:entry_date]}
                    type="date"
                    label={gettext("Date")}
                    phx-change="update_date"
                    class="w-full p-2 border border-gray-300 rounded-md"
                  />

                  <div>
                    <label class="block text-sm font-medium text-gray-500 mb-1">{gettext("Timezone")}</label>
                    <div class="text-lg">{@form[:timezone].value}</div>
                    <.input field={@form[:timezone]} type="hidden" />
                  </div>

                  <.input
                    field={@form[:content]}
                    type="textarea"
                    label={gettext("Content")}
                    rows="10"
                    phx-debounce="500"
                    class="w-full p-2 border border-gray-300 rounded-md focus:ring-2 focus:ring-blue-500 focus:border-blue-500"
                  />

                  <div class="flex justify-end gap-2">
                    <button
                      type="button"
                      phx-click="close_modal"
                      class="px-4 py-2 border border-gray-300 rounded-md text-gray-700 hover:bg-gray-50"
                    >
                      {gettext("Cancel")}
                    </button>
                    <.button
                      variant="primary"
                      class="px-4 py-2 bg-blue-600 text-white rounded-md hover:bg-blue-700"
                    >
                      {gettext("Save")}
                    </.button>
                  </div>
                </.form>
              <% end %>
            </div>
          </div>
        <% end %>
      <% else %>
        <div class="min-h-screen flex flex-col items-center justify-center">
          <h1 class="text-4xl font-bold">{gettext("Your helpful memory app")}</h1>
        </div>
      <% end %>
      <script :type={Phoenix.LiveView.ColocatedHook} name=".NewEntryHook" runtime>
        ({
          mounted() {
            if (this.el.getAttribute('data-new-entry') === 'true') {
              const now = new Date();
              const date = now.toISOString().split('T')[0];
              const timezone = Intl.DateTimeFormat().resolvedOptions().timeZone;
              this.pushEvent("new_entry_date", {date: date, timezone: timezone});
            }
          }
        })
      </script>
    </.app>
    """
  end
end
