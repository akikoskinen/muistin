alias Muistin.Accounts
alias Muistin.Accounts.User
alias Muistin.Repo

Repo.delete_all(User)

{:ok, _user} = Accounts.register_user(%{username: "e2euser", password: "hello world!"})
