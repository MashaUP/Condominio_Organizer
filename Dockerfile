ARG RUBY_VERSION=4.0.10
FROM ruby:$RUBY_VERSION-slim AS base
WORKDIR /rails
# libvips riduce le foto, jemalloc fa usare meno memoria a Ruby, sqlite3 serve per le copie di riserva.
RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y curl libjemalloc2 libvips sqlite3 tzdata && \
    ln -s /usr/lib/$(uname -m)-linux-gnu/libjemalloc.so.2 /usr/local/lib/libjemalloc.so && \
    rm -rf /var/lib/apt/lists /var/cache/apt/archives
ENV RAILS_ENV=production \
    BUNDLE_DEPLOYMENT=1 \
    BUNDLE_PATH=/usr/local/bundle \
    BUNDLE_WITHOUT=development:test \
    LD_PRELOAD=/usr/local/lib/libjemalloc.so

# Qui si compilano le librerie e si preparano stili e script: gli strumenti non finiscono nell'immagine.
FROM base AS build
RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y build-essential git libyaml-dev pkg-config && \
    rm -rf /var/lib/apt/lists /var/cache/apt/archives
COPY Gemfile Gemfile.lock ./
RUN bundle install && rm -rf ~/.bundle "$BUNDLE_PATH"/ruby/*/cache
COPY . .
RUN SECRET_KEY_BASE_DUMMY=1 ruby bin/rails assets:precompile && mkdir -p log storage tmp

FROM base
RUN groupadd --system --gid 1000 rails && \
    useradd rails --uid 1000 --gid 1000 --create-home --shell /bin/bash
USER 1000:1000
COPY --from=build --chown=rails:rails /usr/local/bundle /usr/local/bundle
COPY --from=build --chown=rails:rails /rails /rails
EXPOSE 3000
# Gli script si chiamano con il loro interprete: caricando i file da Windows si perde il permesso di esecuzione.
ENTRYPOINT ["bash", "bin/docker-entrypoint"]
CMD ["ruby", "bin/rails", "server", "-b", "0.0.0.0"]
