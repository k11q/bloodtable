# Thanks

bloodtable is under the MIT licence. It is built with:

- [Blood](https://blood-lang.org), its standard library, and its packages for windows, PostgreSQL, Redis, TLS and Excel
- [SQLite](https://sqlite.org), which is in the public domain
- [DuckDB](https://duckdb.org), MIT licence, which is only downloaded if you install it
- the outline of the land from [Natural Earth](https://www.naturalearthdata.com), which is in the public domain
- the symbols and fonts of macOS

The logos of the databases in `app/ui/logos.blood` are only there to say which database is meant. They are trademarks of their owners, who have nothing
to do with bloodtable. Their colours were changed where they could not be read.

- PostgreSQL, MySQL (only the dolphin), MariaDB, SQLite, DuckDB, Turso (for libSQL), CockroachDB (the mark of Cockroach Labs), TiDB, Redis,
  ClickHouse, MongoDB, Elasticsearch and InfluxDB are from [Simple Icons](https://simpleicons.org) 16.42.0, CC0
- Microsoft SQL Server is from [Simple Icons](https://github.com/simple-icons/simple-icons/tree/12.0.0) 12, CC0, because newer ones do not have it
- The rabbit for Trino, the temple for Oracle, the eye for Cassandra, the sea monster for ScyllaDB, the plates for DynamoDB and the three nodes for Neo4j were drawn for this app
- PGlite is from [its repository](https://github.com/electric-sql/pglite), Apache License 2.0

Oracle does not publish the protocol of its database. `packages/oracle` was written after reading
[python-oracledb](https://github.com/oracle/python-oracledb), Copyright Oracle and its affiliates, Apache License 2.0. How large
objects come with their rows is from [go-ora](https://github.com/sijms/go-ora), MIT licence.

The drivers for [MySQL](https://github.com/k11q/mysql), [SQL Server](https://github.com/k11q/tds), [MongoDB](https://github.com/k11q/mongo)
and [SSH](https://github.com/k11q/sshtunnel), and the [grid](https://github.com/k11q/datagrid), are packages of their own that everyone can use.
