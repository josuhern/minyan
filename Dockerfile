# syntax=docker/dockerfile:1
# Production image: the Rails API also serves the built Angular app from public/,
# so the web app and the API share one origin (as in the original deployment).
#
#   docker build -t minyanim .
#   docker run -p 80:80 -e SECRET_KEY_BASE=... -e DATABASE_URL=... -e SMTP_PASSWORD=... minyanim
#
# See minyanimbackend/README.md for every environment variable.

ARG RUBY_VERSION=4.0.9

# --- Frontend build -----------------------------------------------------------------
FROM docker.io/library/node:26-bookworm-slim AS frontend
WORKDIR /frontend
COPY minyanimfrontend/package.json minyanimfrontend/package-lock.json ./
RUN npm ci --no-audit --no-fund
COPY minyanimfrontend/ ./
RUN npx ng build --configuration production

# --- Rails base -----------------------------------------------------------------------
FROM docker.io/library/ruby:$RUBY_VERSION-slim AS base
WORKDIR /rails
RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y curl libjemalloc2 postgresql-client && \
    ln -s /usr/lib/$(uname -m)-linux-gnu/libjemalloc.so.2 /usr/local/lib/libjemalloc.so && \
    rm -rf /var/lib/apt/lists /var/cache/apt/archives
ENV RAILS_ENV="production" \
    BUNDLE_DEPLOYMENT="1" \
    BUNDLE_PATH="/usr/local/bundle" \
    BUNDLE_WITHOUT="development" \
    LD_PRELOAD="/usr/local/lib/libjemalloc.so"

# --- Gems and app code -----------------------------------------------------------------
FROM base AS build
RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y build-essential git libpq-dev libyaml-dev pkg-config && \
    rm -rf /var/lib/apt/lists /var/cache/apt/archives
COPY minyanimbackend/Gemfile minyanimbackend/Gemfile.lock minyanimbackend/.ruby-version ./
RUN bundle install && \
    rm -rf ~/.bundle/ "${BUNDLE_PATH}"/ruby/*/cache "${BUNDLE_PATH}"/ruby/*/bundler/gems/*/.git && \
    bundle exec bootsnap precompile -j 1 --gemfile
COPY minyanimbackend/ ./
RUN bundle exec bootsnap precompile -j 1 app/ lib/

# --- Final image -------------------------------------------------------------------------
FROM base
RUN groupadd --system --gid 1000 rails && \
    useradd rails --uid 1000 --gid 1000 --create-home --shell /bin/bash
COPY --chown=rails:rails --from=build "${BUNDLE_PATH}" "${BUNDLE_PATH}"
COPY --chown=rails:rails --from=build /rails /rails
COPY --chown=rails:rails --from=frontend /frontend/dist/minyan/browser/ /rails/public/
# Uploaded files (mount a volume here to keep them).
RUN mkdir -p /rails/files && chown rails:rails /rails/files
USER 1000:1000

ENTRYPOINT ["/rails/bin/docker-entrypoint"]
EXPOSE 80
CMD ["./bin/thrust", "./bin/rails", "server"]
