# grocery-planner
My own recipe and grocery planner

## Running the app

### Requirements

- Ruby 3.4.13, installed with [rbenv](https://github.com/rbenv/rbenv). The version is pinned in `.ruby-version`.
- SQLite. It comes with macOS, and nothing else needs installing.

If `ruby -v` doesn't print 3.4.13, your shell isn't picking up rbenv. Run this first, or add `eval "$(rbenv init - zsh)"` to `~/.zshrc`:

```sh
export PATH="$(rbenv root)/shims:$PATH"
```

### First time

```sh
bin/setup
```

This installs the gems, creates the database and starts the server.

### Start the server

```sh
bin/dev
```

Then open http://localhost:3000. Stop it with `Ctrl-C`.

To use another port, run `bin/dev -p 3123`.

### After pulling new changes

```sh
bundle install
bin/rails db:migrate
```

Then restart the server. A running server doesn't pick up database changes until it restarts.

### Your data

Recipes and the weekly plan are stored in `storage/development.sqlite3`. They survive server restarts. Back up that file to keep a copy.

### Tests and checks

```sh
bin/rails test
bin/rubocop
bin/brakeman
```
