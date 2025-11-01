# Phenology triggers and GDD oracle for heat stress protection

This PR adds two independent Clarity contracts to support crop yield protection using GDD accumulation and stage-aware heat triggers.

## Summary

- Introduces a self-contained GDD accumulation oracle that tracks per-location cumulative GDD (centi-degrees) and cumulative heat exposure.
- Adds a stage-specific trigger contract for defining crop growth stages and evaluating heat events within sensitive GDD windows.
- No cross-contract calls or traits; each contract is stand-alone for simplicity and auditability.

## Contracts

1) contracts/gdd-accumulation-oracle.clar
   - Owner-configurable base/upper temperature bounds.
   - Daily recording with monotonic day checks (yyyymmdd), cumulative GDD and heat exposure.
   - Read-only views for config, totals, last recorded day, and GDD preview.

2) contracts/stage-specific-triggers.clar
   - CRUD for stage definitions keyed by (location, id).
   - Current GDD is mirrored via an owner-set value (no external calls).
   - Heat event recording increments counters when within stage GDD range and above threshold.

## Implementation Notes

- Integer-only math; temperatures scaled by 100 to avoid floats.
- Simple access control with owner checks on mutating functions.
- Extensive inline docs and read-only helpers for client integration.

## Testing Hints

- Verify monotonic day updates and zero-initialization on new locations in the oracle.
- Ensure stage boundaries are enforced strictly: gdd-start < gdd-end.
- Simulate heat events below/above thresholds and inside/outside stage windows.

## Risks & Mitigations

- Off-chain mirroring of current GDD for triggers: keep data pipelines consistent; consider periodic reconciliation.
- Parameter misconfiguration: owner-only setters with explicit bounds validation.
