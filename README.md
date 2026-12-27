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
| `packages/sqlite/` | SQLite, using the library that ships with macOS |

The grid is its own package: [k11q/datagrid](https://github.com/k11q/datagrid). Other base packages
start in `packages/`, must not depend on `app/`, and move to their own repository once the app uses
them.
