# bolt

Talks to Neo4j, in pure [Blood](https://blood-lang.org). It speaks versions 4.1 to 4.4, 5.0 to 5.8, 6.0 and 6.1 of the Bolt protocol, which are those
of Neo4j 4.1 and newer.

One connection goes to one server, the one you name. A statement is sent once, and never again by itself. What a server sends is checked
against the bytes that are there before memory is set aside for it.

## Use

```blood
let client = bolt.Client { name: "app/1.0", login: .Some(bolt.Login { user: "ann", password }) }
let c = bolt.Conn.open(httpwire.Server { host: "db.example", port: 7687 }, .None, .Some(tls.TrustStore.system()?), client) { => true }?
defer c.close()
let names = c.run("match (p:Person) return p.name", [], bolt.Way { only_reads: true }) { => !stopped() }?
while (c.next { => !stopped() })? is .Some(row) { show(bolt.told(row[0], 1000).text) }
```

- Without TLS, a login is refused before anything is sent, unless `is_private` says that nobody can listen. The password is cut out of every error.
- Rows come as they are read, and the server waits while nobody asks for more. What a statement changes is kept once its rows have ended, or after
  `finish`, which skips the others. `stop` ends it on the server and takes its changes back.
- If the closure says no, the statement is ended in the same way, and the connection can still be used.
- After `Said` the connection is ready again, but an open transaction is gone. `Error.is_unsure` tells whether a statement may have changed something.
- `told` writes a value as Cypher does, without rounding. If it is not `whole`, it was too long or is of a type that is not known here.
- `name` and `quoted` write names and texts so that nothing in them can become part of a statement.

`only_reads` lets the server refuse changes, but Neo4j does not promise that it always does. A time in a zone with a name is shown in UTC, because the
server does not send the distance. There is no routing in a cluster, no other login than a user and a password, and no TLS before 1.3.

## Test

```sh
blood test -k bolt.
```
