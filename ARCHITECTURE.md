# How bloodtable is built

One program, one state, one direction: something happens and becomes a `Msg`, `App.on` changes the state, and `draw` paints it. What the state
wants from the outside is a `Wish`, which `app/shell/wishes.blood` grants, or a request to a worker in `app/session/`, which answers with a `Reply`.

    window -> Msg -> App.on -> Workspace.on -> state -> draw
                       |            |
                     Wish        Request
                       v            v
      shell/wishes.blood        session/ (a thread for each connection)

## Where things are

A folder is a part of the app that a user could name. In it are what the part knows and does, what paints it (`draw_*`), and its tests (`*_tests`).

| Folder | What it is about |
| --- | --- |
| `shell` | The window: `App`, `Msg`, menus and keys, panes, updates, locking |
| `ui` | What all screens share: style, symbols, themes, menus, dialogs |
| `settings` | What the user chose, and the files that keep it |
| `connections` | The list of connections, the form, passwords, cloud logins, imports from other apps |
| `session` | All work with servers, on its own threads. One file or more for each kind of server |
| `workspace` | One open connection: its tabs, transactions, and how it ends |
| `sidebar` | Tables, queries and history on the left |
| `find` | Finding tables, queries and values |
| `rows` | Rows on screen: cells, changes, filters, columns, the panel on the right |
| `documents` | What MongoDB and Elasticsearch have instead of rows |
| `query` | The editor, what it suggests, results, plans |
| `structure` | Tables themselves: changing them, diagrams, upkeep |
| `transfer` | Import, export, backup, copying and comparing |
| `datafile` | Files with rows, such as CSV, opened as if they were a table |
| `server` | What a server is doing: sessions, users, health, live messages, terminal |
| `boards` | Tiles with charts |
| `maps` | The places in rows on a map |
| `schedule` | What runs by the clock |
| `mcp` | Access for other programs |
| `outside` | The `bloodtable` command in the terminal, which asks the app through `mcp` |

`packages/` has what knows nothing of this app, each with a purpose of its own.

## Rules

`tools/rules.sh` checks those with a star.

- \* Only `main.blood` and `package.blood` are directly in `app/`.
- \* A file has at most 800 lines. Split it by what it is about, not by length.
- \* What paints does not reach files, networks or the clock. It gets all it needs as values.
- \* Lines have at most 160 bytes, unless all they hold is one text without `${`, and new items say `pub` or `priv`.
- \* What makes code hard to read is counted: several statements on a line, long and deep functions, long conditions, many parameters, copies, and
  structs with many fields. `tools/shape.py NAME` shows where.
- Everything is in the namespace `bloodtable` or one below it. Folders are for people: moving a file changes no caller.
- `priv fn` is seen in its namespace, but `priv fn Type.name` only in its own file.
- A state with several fields that belong together is a struct of its own inside the larger one.
- What a kind of server can do is asked once, not compared with `engine ==` where it is needed.
- Commands and their keys are only in the table of `shell/commands.blood`. Symbols and words for states are only in `ui/signs.blood`.
- Structure and behaviour never change in the same commit.

## Where does new code go?

1. A part of the app has it already: there.
2. Two parts need it: with the one that knows what it means. Only what means nothing in particular goes to `ui` or a package.
3. It speaks with a server: `session`, as a request with a reply.
4. It is a new part: a new folder, and a line above.

## A new kind of database

1. `packages/connections` and `packages/sqltext` get its name, its address and how its SQL is written. The compiler then shows each place that has to decide.
2. A file in `session/` connects and answers requests. It ends with `_ => usual(talk, request, …)`, which has an answer for all that the database cannot do.
   `run_start` and `serve` do the rest, and `guarded` keeps a read-only connection read-only if the server has no such sessions.
3. `connections/abilities.blood` says what the app offers there. Compare with `engine ==` only for SQL and words that no other database has.
4. Its tests need a real server, so they have `@tag("local")`.
