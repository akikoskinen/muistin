# Muistin

## Development

To start the development server:

* Run `podman-compose up`

Now you can visit [`localhost:4000`](http://localhost:4000) from your browser.

The application runs only within a container, so all `mix` etc. commands should be run within the container.
For example to run precommit tasks, it's something like:

```bash
podman-compose exec -e MIX_ENV=test app mix precommit
```

### Localization

precommit checks if localization template files (.pot) are out-of-sync.

To update all the localization files:

```bash
mix gettext.extract --merge
```

That runs both `mix gettext.extract` and `mix gettext.merge`.
They can also be run separtely to get more control over what happens.

### Browser (E2E) tests

End-to-end tests run in a headless browser using [Playwright](https://playwright.dev) (container named `e2e`).
The tests are in the `e2e/` directory.

The tests run against a dedicated Phoenix instance (container named `app-test`).

These two cointainers are in a compose profile called `e2e`, so they can be handled separately from any other containers.
This is why the following commands have the `--profile e2e` option.

Source changes are automatically taken into use in the containers.
Rebuilding is only needed when Containerfile changes, but can be done with:

```bash
podman-compose --profile e2e build app-test e2e
```

Run all the browser tests.
This also starts the test server (`app-test`) automatically.

```bash
podman-compose --profile e2e run --rm e2e
```

Videos of failed tests, screenshots and traces are written to `e2e/test-results/`, and an HTML report to `e2e/playwright-report/`.
To record a video of every test, set `E2E_VIDEO=all`:

```bash
podman-compose --profile e2e run --rm -e E2E_VIDEO=all e2e
```

Run a single test file (arguments are passed straight to `playwright test`):

```bash
podman-compose --profile e2e run --rm e2e tests/entries.spec.ts
```

## Ports

Each environment sets its own default HTTP port.
The `PORT` environment variable can be used to change it.

## Release and production

Production image can be built with:

```bash
podman build --target prod -t muistin:prod .
```

The production image needs some setup to run.

The database is stored in the `/app/data` directory within the container, so the contents of that directory should survive container restarts.
For example mount a directory from the host into the container.
The user within the container needs to have read and write permissions for that directory.

A secret value needs to be provided as a `SECRET_KEY_BASE` environment variable.
The value has some requirements, for example it needs to be long enough.
`mix phx.gen.secret` can be used to generate such a value.

Set the service's public hostname with a `PHX_HOST` environment variable.
This is used to generate absolute URLs to the service (for example in the emails the service might send) and some other purposes.
The value contains just the hostname, no protocol, no port.

The container running command could thus look something like this:

```bash
podman run -d --name muistin-prod     \
    -p 4000:4000                      \
    -v $(pwd)/data:/app/data          \
    -e SECRET_KEY_BASE=your_secret    \
    -e PHX_HOST=mymuistin.example     \
    muistin:prod
```

## Tools

### Changing a user's password

A user's password can be changed from the command line.
Depending on the environment starting of the tool is a bit different.

On a development environment (where `mix` is available) run:

```bash
mix muistin.change_password USERNAME
```

On a production environment run:

```bash
/app/release/bin/muistin eval 'Muistin.PasswordCli.change("USERNAME")'
```

The password is queried in the shell.
