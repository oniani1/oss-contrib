# Hint: Rust + pgrx (Postgres extensions)

Loaded when the target repo has `Cargo.toml` with `pgrx` in dependencies. Covers pitfalls from the pg_grpc session.

## pgrx Docker setup

### Non-root user + chown'd PG dirs

**Problem**: `initdb` refuses to run as root. But a default Docker container runs as root.

**Workaround**: use a Dockerfile that creates a non-root user and chowns the Postgres install dirs to it. Exact pattern from `pg_grpc_repro/Dockerfile.pgrx`:

```dockerfile
FROM rust:1-bookworm

RUN apt-get update -qq && apt-get install -y -qq \
    build-essential clang libclang-dev libreadline-dev zlib1g-dev \
    flex bison libxml2-dev libssl-dev pkg-config protobuf-compiler \
    curl ca-certificates gnupg lsb-release sudo >/dev/null && \
    echo 'deb http://apt.postgresql.org/pub/repos/apt bookworm-pgdg main' > /etc/apt/sources.list.d/pgdg.list && \
    curl -s https://www.postgresql.org/media/keys/ACCC4CF8.asc | gpg --dearmor > /etc/apt/trusted.gpg.d/pgdg.gpg && \
    apt-get update -qq && \
    apt-get install -y -qq postgresql-15 postgresql-server-dev-15 >/dev/null && \
    useradd -m -s /bin/bash dev && \
    echo 'dev ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/dev && \
    chown -R dev:dev /usr/share/postgresql/15/extension /usr/lib/postgresql/15/lib

RUN rustup component add clippy

USER dev
WORKDIR /home/dev
ENV PATH=/home/dev/.cargo/bin:/usr/local/cargo/bin:$PATH
RUN cargo install cargo-pgrx --version 0.17.0 --locked && \
    cargo pgrx init --pg15=/usr/lib/postgresql/15/bin/pg_config
```

When running tests, pass `-e USER=dev`:

```bash
MSYS_NO_PATHCONV=1 docker run --rm -e USER=dev \
    -v /path/to/extension:/work:ro \
    pgrx-image:latest \
    bash -c "cp -r /work /home/dev/ext && cd /home/dev/ext && cargo pgrx test pg15"
```

### MSYS_NO_PATHCONV

Same as Node hint. Git Bash needs it for Docker volume mounts.

## pgrx version pinning

**Problem**: pgrx depends on a specific prost-types major. If you mix pgrx with tonic or prost-reflect that use a different prost-types major, linking fails.

**Pattern**: pin exactly in Cargo.toml:

```toml
pgrx        = "=0.17.0"
tonic       = "0.14"           # uses prost-types 0.14
prost-reflect = "0.16"         # uses prost-types 0.14
protox      = "0.9"            # uses prost-types 0.14
```

Don't bump any of these independently. `cargo pgrx test pg18` after every dep change.

## Common bugs in pgrx extensions

- **Panics across pgrx FFI**: Rust panics unwinding into Postgres's setjmp/longjmp is UB. All pgrx-exposed functions must convert Rust errors to `pgrx::error!("...")` at the boundary.
- **`unwrap()` in library code**: same reason. Pgrx only tolerates unwrap in tests.
- **Shared state across SQL calls**: pgrx backends are per-connection. Static `HashMap`s accumulate forever if no eviction. Unbounded growth is a real concern for long-lived backends.
- **Wrong `prost-types` version**: usually surfaces as "trait bound not satisfied" at build time.
- **tokio multi-thread runtime in a pgrx extension**: unsafe. Use `tokio::runtime::Builder::new_current_thread()`.

## cargo pgrx commands

- `cargo pgrx init --pgN=/path/to/pg_config` — one-time, creates `~/.pgrx/data-N`
- `cargo pgrx run pgN` — build + start Postgres with extension loaded, drops you in psql
- `cargo pgrx test pgN` — run `#[pg_test]` tests in real Postgres
- `cargo pgrx test pgN <test-name>` — run a single test
- `cargo pgrx install --release` — install to system Postgres
- `cargo pgrx package` — build a distributable artifact

## Reproducer scaffold

`starters/reproducers/rust-pgrx/` has a working template:
- `Cargo.toml` with the pinned dep versions
- `Dockerfile.pgrx` (non-root user, chown'd dirs)
- `src/lib.rs` stub with `pg_module_magic!()` and empty `#[pg_extern]` placeholder
- `src/tests/` scaffold with a sample `#[pg_test]` that mirrors the target's test style

Copy suspect code byte-identically from the target; don't paraphrase.

## Common sibling patterns to scan

When one bug is flagged, propagator should check:

- Missing `catch_unwind` around tokio `block_on` → check all async entry points
- `unwrap()` in library code → grep all `*.rs` under `src/` (excluding tests)
- Unbounded static HashMap → find all `static *: LazyLock<RwLock<HashMap<...>>>` declarations
- Codec short-circuits on empty input → find all `Decoder` impls
- Tokio runtime creation inside a loop → grep for `Builder::new_*_thread()` in pgrx-exposed functions

## Runtime-specific gotchas

- **Connection per SQL call is expected**: don't cache tokio runtimes in statics. Fresh runtime per `#[pg_extern]` invocation.
- **superuser extension**: extensions marked `superuser = true` in the control file can do SSRF, file access, etc. Security-auditor flags this explicitly.
