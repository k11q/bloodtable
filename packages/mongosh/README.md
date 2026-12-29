# mongosh

Reads what people type in the style of `mongosh`, and says which command to send to MongoDB, in pure
[Blood](https://blood-lang.org). It never connects to anything.

There is no JavaScript engine: variables, functions, `forEach`, `print` and arithmetic are refused, with a
message that says so. An unknown method or option is refused too, because without it a command could change
more than it should.

## Use

```blood
for span in mongosh.statements(text) {
    match mongosh.read(text[span.start..span.end], "shop")? {
        .Use(name) => database = name.clone()
        .Send(request) => if request.effect == .Reads { conn.command(request.database, request.command)? }
    }
}
```

- `tokens(text)` has the parts to colour, and `statement_at(text, cursor)` the statement to run.
- `Request.answer` says what to show: the rows of a cursor, one document, a number, a field, or how many
  documents changed. `Request.limit` is the limit that the user gave to a `find`.
- `Problem.at` is a byte offset into the text that `read` got.
- `effect(command)` tells whether a command `Reads`, `Changes` something, or `Destroys` a lot. It goes by the
  command alone, and says `Changes` when unsure.
- `write(database, command, current)` turns a command back into the statement that a person would type.

## Test

```sh
blood test -k mongosh.
```
