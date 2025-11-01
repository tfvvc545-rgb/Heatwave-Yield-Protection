# Heatwave-Yield-Protection

Crop yield protection based on cumulative degree-days (GDD) and heatwave events, built with Hiro Clarinet and Clarity smart contracts.

This repository contains two independent Clarity contracts with no cross-contract calls:

- gdd-accumulation-oracle.clar — Tracks daily and cumulative Growing Degree Days (GDD) and heatwave exposure per location.
- stage-specific-triggers.clar — Maintains phenology (crop growth stages) keyed by cumulative GDD and exposes stage-aware heat stress triggers.

Both contracts are intentionally simple, self-contained, and focused on core functionality.

## Overview

- GDD accumulation: Per-location cumulative GDD is computed using integer-scaled temperatures (×100) to avoid floating point arithmetic. Base and upper temperature bounds are configurable by contract owner.
- Heatwave exposure: Per-location running totals of heatwave-hours are recorded alongside GDD.
- Stage triggers: Users can define crop stages (e.g., vegetative, flowering) by GDD ranges and evaluate whether heat events should trigger a warning during sensitive windows.

## Project layout

- contracts/ — Clarity contracts (*.clar)
- tests/ — Place tests here (Vitest + Clarinet test runner)
- settings/ — Network configuration
- Clarinet.toml — Project manifest
- package.json — NPM metadata and test scripts

## Commands

- clarinet check — Validate contract syntax
- clarinet console — Local REPL for calling contract functions
- clarinet test — Run tests (JS/TS via Vitest)

## Data model (high level)

gdd-accumulation-oracle
- admin (constant)
- config: { base: uint, upper: uint }
- cumulative-gdd: { location: (buff 34) } → uint
- cumulative-heat: { location: (buff 34) } → uint
- last-day: { location: (buff 34) } → uint (yyyymmdd)

stage-specific-triggers
- admin (constant)
- stage: { location: (buff 34), id: uint } → {
  name: (string-ascii 32), gdd-start: uint, gdd-end: uint,
  heat-threshold: uint
}
- current-gdd: { location: (buff 34) } → uint
- heat-events: { location: (buff 34), stage-id: uint } → uint

Locations are arbitrary identifiers (suggested: 34-byte buffers for flexibility).
Temperatures are integers scaled by 100 (e.g., 26.50°C → 2650).

## Typical workflow

1) Initialize project
   - Already scaffolded with clarinet new
2) Define contracts
   - contracts/gdd-accumulation-oracle.clar
   - contracts/stage-specific-triggers.clar
3) Validate
   - clarinet check
4) Iterate with tests
   - Add scenarios in tests/ and run clarinet test

## Security and trust model

- Owner-configurable parameters; write operations are restricted to the owner or designated writers (where applicable).
- No cross-contract calls or traits; each contract is self-contained.
- Integer math only; no floating point.

## Development notes

- Keep location identifiers consistent across contracts if you mirror data off-chain.
- For production deployments, add access controls for data writers and consider on-chain verification strategies.

## License

MIT
