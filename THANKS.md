# Thanks

bloodtable is under the MIT licence. It is built with:

- [Blood](https://blood-lang.org), its standard library, and its packages for windows, PostgreSQL, Redis, TLS, Excel and SVG
- [SQLite](https://sqlite.org), which is in the public domain
- [DuckDB](https://duckdb.org), MIT licence, which is only downloaded if you install it
- the outline of the land from [Natural Earth](https://www.naturalearthdata.com), which is in the public domain
- the symbols and fonts of macOS, on a Mac
- drawings from [Lucide](https://lucide.dev) 1.98.0 in place of those symbols on Linux, ISC licence, which is below
- [wgpu-native](https://github.com/gfx-rs/wgpu-native) 29.0.1.1, which comes with the files for Linux, MIT licence, which is below too
- the [runtime](https://github.com/AppImage/type2-runtime) 20251108 that starts the AppImage, MIT licence. In it are musl, mimalloc (both MIT), squashfuse, Zstandard
  (both BSD), zlib (zlib licence) and libfuse (LGPL 2.1). All of these licences are in the AppImage, and in `packaging/linux/runtime_licenses.txt`
- [Inno Setup](https://jrsoftware.org/isinfo.php) 6, which makes the installer for Windows and is in it, [its own licence](https://jrsoftware.org/files/is/license.txt)
- `vcruntime140.dll` of Microsoft Visual C++, which comes with the files for Windows. Microsoft's terms for Visual Studio allow to pass it on

The logos of the databases in `app/ui/logos.blood` are only there to say which database is meant. They are trademarks of their owners, who have nothing
to do with bloodtable. Their colours were changed where they could not be read.

- PostgreSQL, MySQL (only the dolphin), MariaDB, SQLite, DuckDB, Turso (for libSQL), Cloudflare (for D1), CockroachDB (the mark of Cockroach Labs), TiDB, Redis,
  ClickHouse, MongoDB, Elasticsearch and InfluxDB are from [Simple Icons](https://simpleicons.org) 16.42.0, CC0
- Microsoft SQL Server is from [Simple Icons](https://github.com/simple-icons/simple-icons/tree/12.0.0) 12, CC0, because newer ones do not have it
- The rabbit for Trino, the temple for Oracle, the eye for Cassandra, the sea monster for ScyllaDB, the plates for DynamoDB, the three leaves for Convex, the gear for etcd and the three nodes for Neo4j were drawn for this app
- PGlite is from [its repository](https://github.com/electric-sql/pglite), Apache License 2.0

Oracle does not publish the protocol of its database. `packages/oracle` was written after reading
[python-oracledb](https://github.com/oracle/python-oracledb), Copyright Oracle and its affiliates, Apache License 2.0. How large
objects come with their rows is from [go-ora](https://github.com/sijms/go-ora), MIT licence.

The drivers for [MySQL](https://github.com/k11q/mysql), [SQL Server](https://github.com/k11q/tds), [MongoDB](https://github.com/k11q/mongo)
and [SSH](https://github.com/k11q/sshtunnel), and the [grid](https://github.com/k11q/datagrid), are packages of their own that everyone can use.

The symbols for Linux in `packages/symbols/src/drawings.blood` are those of Lucide, with its circles and rectangles written as paths. Drawn for this app are
the filled ones (circle, square with a check, key, lock, hand, pin, play, pause, star, stop and the lower third of a window), which follow the outlines of Lucide where
it has them, the cylinder, and the list in a frame. None is from Apple.

## The licence of Lucide

```
ISC License

Copyright (c) 2026 Lucide Icons and Contributors

Permission to use, copy, modify, and/or distribute this software for any
purpose with or without fee is hereby granted, provided that the above
copyright notice and this permission notice appear in all copies.

THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES
WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF
MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR
ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES
WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN
ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF
OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

---

The following Lucide icons are derived from the Feather project:

airplay, alert-circle, alert-octagon, alert-triangle, aperture, arrow-down-circle, arrow-down-left, arrow-down-right, arrow-down, arrow-left-circle, arrow-left, arrow-right-circle, arrow-right, arrow-up-circle, arrow-up-left, arrow-up-right, arrow-up, at-sign, calendar, cast, check, chevron-down, chevron-left, chevron-right, chevron-up, chevrons-down, chevrons-left, chevrons-right, chevrons-up, circle, clipboard, clock, code, columns, command, compass, corner-down-left, corner-down-right, corner-left-down, corner-left-up, corner-right-down, corner-right-up, corner-up-left, corner-up-right, crosshair, database, divide-circle, divide-square, dollar-sign, download, external-link, feather, frown, hash, headphones, help-circle, info, italic, key, layout, life-buoy, link-2, link, loader, lock, log-in, log-out, maximize, meh, minimize, minimize-2, minus-circle, minus-square, minus, monitor, moon, more-horizontal, more-vertical, move, music, navigation-2, navigation, octagon, pause-circle, percent, plus-circle, plus-square, plus, power, radio, rss, search, server, share, shopping-bag, sidebar, smartphone, smile, square, table-2, tablet, target, terminal, trash-2, trash, triangle, tv, type, upload, x-circle, x-octagon, x-square, x, zoom-in, zoom-out

The MIT License (MIT) (for the icons listed above)

Copyright (c) 2013-present Cole Bemis

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## wgpu-native

```
MIT License

Copyright (c) 2021 The gfx-rs developers

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```
