# Rust + pgrx reproducer starter

Starter scaffold for reproducing bugs in Postgres extensions built with pgrx. Used by the oss-contrib plugin's reproducer-builder agent (stage 8).

## What to fill in

1. **Cargo.toml**: pin the exact versions from the target extension's Cargo.toml. Critical: pgrx, tonic, prost-reflect, protox must all agree on prost-types major.
2. **src/lib.rs**: replace the `COPIED CODE` block with byte-identical copies from the target.
3. **src/tests/mod.rs**: write a regression test that fails pre-fix, passes post-fix.
4. **.pgrx/** not included; `cargo pgrx init --pgN=...` creates it inside the container.

## Build and run

```bash
# Build the Docker image (one-time per PG version)
docker build -f Dockerfile.pgrx -t repro-pgrx --build-arg PG_VERSION=15 .

# Run the regression test
MSYS_NO_PATHCONV=1 docker run --rm -e USER=dev \
    -v "$(pwd):/work:ro" repro-pgrx \
    bash -c "cp -r /work /home/dev/repro && cd /home/dev/repro && cargo pgrx test pg15 regression_reproduces_bug"
```

## Services

If the target extension talks to external services (grpc, http, S3, etc.), include a `docker-compose.yml` that starts them on a Docker network and connect the pgrx test container to the same network.

Example (from pg_grpc):

```yaml
version: "3.8"
services:
  grpcbin:
    image: moul/grpcbin
    networks: [default]
networks:
  default:
    name: repro-net
```

Then:

```bash
docker compose up -d
docker run --rm --network repro-net -e USER=dev \
    -v "$(pwd):/work:ro" repro-pgrx \
    bash -c "cp -r /work /home/dev/repro && cd /home/dev/repro && cargo pgrx test pg15 regression_reproduces_bug"
docker compose down
```

## Evidence labels this reproducer can earn

If the reproducer compiles and the regression test fails:
- `repro-proven`

If the test fails against live infra (docker compose services):
- `live-verified`

After applying the proposed fix (`fix.patch`), if the test passes:
- `fix-verified-offline` (no services) or `fix-verified-live` (with services)

See `rules/verification-depth.md` in the plugin for the full label spec.
