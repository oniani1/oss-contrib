# Generic Rust Dockerfile for reproducers (non-pgrx).
# For pgrx, use pgrx.Dockerfile instead.

FROM rust:1-bookworm

RUN apt-get update -qq && apt-get install -y -qq --no-install-recommends \
    build-essential clang libclang-dev pkg-config libssl-dev git jq >/dev/null

WORKDIR /work

COPY Cargo.toml Cargo.lock ./
# Warm up dep cache
RUN mkdir src && echo 'fn main() {}' > src/main.rs && cargo build --release && rm -rf src target/release/repro*

COPY . .

RUN cargo build --release

CMD ["./target/release/repro"]
