#!/bin/sh
# Dev entrypoint for the Rails API container (see the repo-level compose.yaml).
set -e

cd /app

# A server.pid left over from a previous run (in the bind-mounted tmp/) blocks Puma.
rm -f tmp/pids/server.pid

# Gemfile may have changed since the image was built.
bundle check >/dev/null 2>&1 || bundle install

# First boot: create the databases, load the schema, and seed (root user + user types).
# Later boots: just apply any pending migrations, so local data is kept.
if bundle exec rails runner 'exit(ActiveRecord::Base.connection.table_exists?(:users) ? 0 : 1)' >/dev/null 2>&1; then
  echo "[entrypoint] Database present; running pending migrations"
  bundle exec rails db:migrate
else
  echo "[entrypoint] Fresh database; creating, loading schema, seeding"
  bundle exec rails db:create
  bundle exec rails db:schema:load
  bundle exec rails db:seed
fi

exec "$@"
