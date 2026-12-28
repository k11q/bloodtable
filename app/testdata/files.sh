# Files in the home folder of the SSH test server, for the tests of SQLite on a server.
cd ~me
for name in same work stopped "it's \$HOME"; do
    sqlite3 "$name.db" "pragma journal_mode = wal; create table t(id integer primary key, a, b); insert into t values (1, 1.5, x'00ff27'), (2, null, 'ü')" >/dev/null
done
# These are not databases, so sqlite3 cannot copy them.
yes junk | head -c 8192 > junk.db
cp junk.db busy.db
echo x > busy.db-wal
chown me . *.db*
