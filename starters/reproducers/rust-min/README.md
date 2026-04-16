# Rust reproducer starter (non-pgrx)

Minimal Rust scaffold for reproducing bugs in generic Rust libraries and applications. Use this when the target is a Rust project without pgrx.

## Fill in

1. `Cargo.toml` dependencies from the target.
2. `src/main.rs` with copied code + driver.

## Build and run

```bash
cargo build --release
./target/release/repro
```

No Docker required for offline reproduction. If the target needs services (databases, message queues, etc.), add a `docker-compose.yml` and document the startup order in this README.

## Evidence labels

- `repro-proven` — `cargo build` succeeds and `./target/release/repro` exits non-zero with the expected error.
- `live-verified` — same, with services running via compose.
- `fix-verified-offline` — after applying `fix.patch`, `cargo test` or `repro` passes.
