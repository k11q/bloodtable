# bloodtable

A native database client for macOS, written in [Blood](https://blood-lang.org).

Early development: it currently shows a grid of generated data. Do not use it with real databases.

## Run

Needs macOS 15 or later on Apple silicon, Blood 0.0.25 and `brew install llvm`.

```sh
. tools/env.sh
blood run bloodtable.main
```

`./check.sh` runs the type checks, lint and tests that must pass before each commit.

## Layout

| Path | Contents |
|---|---|
| `app/` | The application |
| `packages/datagrid/layout.blood` | Row and column positions, visibility, hit testing |
| `packages/datagrid/grid.blood` | Grid state and the actions that change it |
| `packages/datagrid/view.blood` | Painting and input |

Tests sit beside each file as `*_tests.blood`. Packages under `packages/` must not depend on
`app/`, so that each can be published as its own repository.
