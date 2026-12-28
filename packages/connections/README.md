# connections

What the app knows about a database connection, in pure [Blood](https://blood-lang.org). Nothing
here touches files, networks, the Keychain or the window.

- `Connection` is one saved connection, always without its password.
- `Engine.info` describes each database. A new one starts there.
- `read_url` and `write_url` turn addresses such as `postgres://me@host/shop` into a connection and back.
- `Draft` is a connection while it is typed in the form.
- `Library` is the list of connections, and its file format.
