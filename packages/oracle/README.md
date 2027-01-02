# oracle

Talks to Oracle Database 12.1 and newer, in pure [Blood](https://blood-lang.org), without Oracle's client. Oracle does not publish its protocol, so
this follows what [python-oracledb](https://github.com/oracle/python-oracledb) does. It was tried with Oracle Database 23.26.4 Free, without TLS.

One connection goes to one server, the one you name. A statement is sent once, and never again by itself. What a server sends is checked against the
bytes that are there before memory is set aside for it.

## Use

```blood
let client = oracle.Client { name: "my app", login: oracle.Login { user: "ann", password }, target: .Service("shop") }
let server = httpwire.Server { host: "db.example", port: 2484 }
let c = oracle.Conn.open(server, .None, .Some(tls.TrustStore.system()?), client) { => true }?
defer c.close()
let a = c.query("select name from items", 1000, false) { => !stopped() }?
loop {
    for row in a.rows { if row[0] is .Bytes(raw) { show(oracle.told(a.columns[0].kind, raw).text) } }
    if !a.more { break }
    c.more(mut a, 1000) { => !stopped() }?
}
```

- **Without TLS, everything can be read on the way** except for the password, and who reads the login can try to guess the password. Only TLS 1.3 is
  known, which Oracle has since 23ai. Oracle's own encryption and client certificates are not known.
- `Error.Moved` is the listener naming another server. Nothing is asked there until you call `Conn.open` for it with its text in `Client.about`.
- What a statement changed is kept only after `commit`, or at once with `keep`. What defines tables is always kept at once.
- When `going` returns false, the server is told to stop. If it says that it did, the error is `Said` with the code 1013, and the connection is still
  good. Otherwise it is `Stopped`.
- `Error.is_unsure` tells whether a statement that failed may have run.
- `told` writes a value without rounding, also numbers with 38 digits. If it is not `whole`, it was not understood. `literal` turns it back into SQL.
- CLOB and BLOB come as a place, and `Conn.read` reads from there. With `Client.early`, their start comes with the row, which is a hundred times faster
  for a page of short ones. If `start` is all of it, do not read: a short JSON has nothing at its place.
- JSON comes as its text, a vector as a CLOB and a BOOLEAN as the number 1 or 0. Objects, XMLTYPE, BFILE and cursors come as `Hidden`.

There are no bound values, no batches and no results that a block returns by itself.

## Test

```sh
blood test -k oracle.
```
