# sqltext

Splits SQL into tokens and statements, for SQLite, PostgreSQL and MySQL, in pure
[Blood](https://blood-lang.org). Use it to highlight SQL, or to run a script one statement at a
time.

It knows about quoted text, nested comments, PostgreSQL's `$$` strings and `E'...'` escapes, and
the semicolons inside triggers and SQL-standard function bodies. It does not parse or check SQL,
and never fails: unfinished text runs to the end.

## Use

```blood
let sql = "select 1; select ';'"
for span in sqltext.statements(sql, .Sqlite) {
    run(sql[span.start..span.end])
}

for token in sqltext.tokens(sql, .Postgres) {
    if token.kind == .Keyword { highlight(token.start, token.end) }
}
```

`sqltext.statement_at(sql, dialect, cursor)` finds the statement to run for a cursor position.

`sqltext.effect(sql, dialect)` tells whether a statement `Reads`, `Changes` something, or `Destroys`
a lot, such as a `delete` without `where`. It goes by the text alone: a function called by a query can
still change something.

## Test

```sh
blood test
```
