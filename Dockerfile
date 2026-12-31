ARG RUBY_VERSION=4.1.0
FROM ruby:${RUBY_VERSION}-slim AS base
ENV BUNDLE_PATH="/usr/local/bundle"

WORKDIR /rails

# 実行時に必要な最低限のパッケージ（MySQLクライアントライブラリ、タイムゾーン等）
RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y \
    curl \
    default-mysql-client \
    libmariadb3 \
    libvips \
    tzdata && \
    rm -rf /var/lib/apt/lists/*

# ------------------------------------------------------------------
# 共通ビルド用ステージ（GemのコンパイルにCコンパイラやヘッダが必要）
# ------------------------------------------------------------------
FROM base AS build-base

RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y \
    build-essential \
    default-libmysqlclient-dev \
    git \
    pkg-config && \
    rm -rf /var/lib/apt/lists/*

# ------------------------------------------------------------------
# 開発環境ステージ（全Gemを入れる）
# ------------------------------------------------------------------
FROM build-base AS development

ENV RAILS_ENV="development"

COPY .ruby-version Gemfile Gemfile.lock ./

RUN bundle install

COPY . .

RUN chmod +x /rails/bin/docker-entrypoint

EXPOSE 3000
ENTRYPOINT ["/rails/bin/docker-entrypoint"]
CMD ["./bin/rails", "server", "-b", "0.0.0.0", "-p", "3000"]

# ------------------------------------------------------------------
# 本番ビルドステージ（本番Gemのみ入れる）
# ------------------------------------------------------------------
FROM build-base AS build-prod

ENV RAILS_ENV="production" \
    BUNDLE_DEPLOYMENT="1" \
    BUNDLE_WITHOUT="development:test"

COPY .ruby-version Gemfile Gemfile.lock ./

RUN bundle install && \
    rm -rf ~/.bundle/ "${BUNDLE_PATH}"/ruby/*/cache "${BUNDLE_PATH}"/ruby/*/bundler/gems/*/.git

COPY . .

# ------------------------------------------------------------------
# 本番環境ステージ（ECS / ECR Push用）
# ------------------------------------------------------------------
FROM base AS production

ENV RAILS_ENV="production" \
    BUNDLE_DEPLOYMENT="1" \
    BUNDLE_WITHOUT="development:test"

# buildステージからインストール済みのGemとアプリコードのみをコピー
COPY --from=build-prod /usr/local/bundle /usr/local/bundle
COPY --from=build-prod /rails /rails

# セキュリティのため非rootユーザーで実行
RUN groupadd --system --gid 1000 rails && \
    useradd rails --uid 1000 --gid 1000 --create-home --shell /bin/bash && \
    chown -R rails:rails db log storage tmp && \
    chmod +x /rails/bin/docker-entrypoint

USER 1000:1000

EXPOSE 3000
ENTRYPOINT ["/rails/bin/docker-entrypoint"]
CMD ["./bin/rails", "server", "-b", "0.0.0.0", "-p", "3000"]
