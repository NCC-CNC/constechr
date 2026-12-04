# Sparse goals rounded to the WTW config's 7 decimal places

## Status

Accepted (issue #171, 2026-12-04)

## Context

`write_wtw_sparse_project()` wrote each layer's goal to `layers.csv` at
the metadata's full precision (for example 0.588198337575679). The
standard WTW project stores goals in its `-configs.yaml` through
`yaml::write_yaml()`, and those are the goals the WTW app solves with. A
parity check on the South Western Ontario AOI (NAT_DATA_20261202) found
1,038 of 1,559 theme goals differing from the config by about 1e-7.
Targets are `floor(total * goal * 1e3) / 1e3`, so the difference can
change a target.

The issue first proposed 7 significant digits (`signif()`). yaml 2.3
keeps 7 **decimal places**, not significant digits: 0.0617862704675645
is written as `0.0617863`. Below 1e-4 it switches to scientific notation
(0.00001234567891 as `1.2345679e-05`, 8 significant digits).

## Decision

1. `write_wtw_sparse_project()` gains `goal_decimals = 7` and writes
   `round(goal, goal_decimals)` in `layers.csv` and its returned table
   (the owner's decision on issue #171). `NULL` or `Inf` keeps the
   metadata's full precision. Any whole number of 0 or more is accepted;
   negative and fractional values are errors.
2. The rounding is applied once, where the metadata is joined to the
   layers, so the file and the returned table cannot differ.
   `wtw-metadata.csv` is not changed.
3. The default is documented as matching `yaml::write_yaml()` for goals
   from 1e-4 to 1. A test pins that against yaml for goals in that range
   that are not exact halfway ties at the 8th decimal place; yaml is in
   `Suggests` and the test is skipped without it.

## Consequences

- By default the sparse goals equal the standard project's config, so
  both formats give the same targets.
- They can still differ on an exact halfway tie at the 8th decimal place
  (R's `round()` and yaml's formatting may break ties differently) and on
  goals below 1e-4. Neither is expected in NAT_DATA goals; a caller who
  needs them identical can pass `goal_decimals = NULL` and round as the
  config does.
- The owner noted that 3 significant figures would likely be enough.
  Changing that would change both formats (the standard config too), so
  it is not done here; `goal_decimals` lets a caller choose fewer places.
- If a later yaml version changes its default precision, the test fails
  and this default needs revisiting.
