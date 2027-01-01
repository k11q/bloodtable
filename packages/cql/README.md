# cql

Talks to Cassandra and ScyllaDB, in pure [Blood](https://blood-lang.org). It speaks version 4 of their binary protocol, which ScyllaDB
and every Cassandra since 2.2 know.

One connection goes to one server, the one you name. A statement is sent once, and never again by itself. What a server sends is checked
against the bytes that are there before memory is set aside for it.

## Use

```blood
let client = cql.Client { name: "my app", login: .Some(cql.Login { user: "ann", password }) }
let c = cql.Conn.open(httpwire.Server { host: "db.example", port: 9042 }, .None, .Some(tls.TrustStore.system()?), client) { => true }?
defer c.close()
let state: Option<Vec<u8>> = .None
loop {
    let a = c.query("select name from shop.items", cql.Page { size: 1000, state }) { => !stopped() }?
    while a.next()? is .Some(row) { if row[0] is .Some(raw) { show(cql.told(a.columns[0].kind, raw, 1000).text) } }
    state = a.state.clone()
    if state is .None { break }
}
```

- A page can be short or empty while more follow. Only an `Answer` without a `state` is the last one.
- `Error.is_unsure` tells whether a statement that failed may have run. After `Lost`, `Stopped` and `Large` the connection cannot be used
  any more. The protocol cannot stop a statement, so the server may go on with it.
- `told` writes a value as CQL does, without rounding. If it is not `whole`, it was too long or not understood.
- `literal(kind, text)` turns such a text back into CQL. What is no value of that type becomes a text in quotes, so nothing in it can become
  part of the statement.

There is no compression, no prepared statement, no batch message, and no login other than with a user and a password.

## Test

```sh
blood test -k cql.
```
