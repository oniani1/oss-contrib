# Dockerfile for building and testing pgrx-based reproducers.
# Non-root user required because initdb refuses to run as root.
# PG_VERSION build arg controls which Postgres version to install.

ARG PG_VERSION=15

FROM rust:1-bookworm

ARG PG_VERSION=15

RUN apt-get update -qq && apt-get install -y -qq \
    build-essential clang libclang-dev libreadline-dev zlib1g-dev \
    flex bison libxml2-dev libssl-dev pkg-config protobuf-compiler \
    curl ca-certificates gnupg lsb-release sudo jq >/dev/null && \
    echo 'deb http://apt.postgresql.org/pub/repos/apt bookworm-pgdg main' > /etc/apt/sources.list.d/pgdg.list && \
    curl -s https://www.postgresql.org/media/keys/ACCC4CF8.asc | gpg --dearmor > /etc/apt/trusted.gpg.d/pgdg.gpg && \
    apt-get update -qq && \
    apt-get install -y -qq "postgresql-${PG_VERSION}" "postgresql-server-dev-${PG_VERSION}" >/dev/null && \
    useradd -m -s /bin/bash dev && \
    echo 'dev ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/dev && \
    chown -R dev:dev "/usr/share/postgresql/${PG_VERSION}/extension" "/usr/lib/postgresql/${PG_VERSION}/lib"

RUN rustup component add clippy

USER dev
WORKDIR /home/dev
ENV PATH=/home/dev/.cargo/bin:/usr/local/cargo/bin:$PATH
RUN cargo install cargo-pgrx --version 0.17.0 --locked 2>&1 | tail -2 && \
    cargo pgrx init --pg${PG_VERSION}=/usr/lib/postgresql/${PG_VERSION}/bin/pg_config 2>&1 | tail -5

# Usage:
#   docker build -f pgrx.Dockerfile -t repro-pgrx --build-arg PG_VERSION=15 .
#   docker run --rm -e USER=dev -v "$(pwd):/work:ro" repro-pgrx \
#       bash -c "cp -r /work /home/dev/repro && cd /home/dev/repro && cargo pgrx test pg15"
