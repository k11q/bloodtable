#!/bin/zsh
# kerberos.sh COMMAND...: runs COMMAND with a Kerberos server and a PostgreSQL that only lets people with a ticket in, both on this Mac and
# in a temporary folder. Needs `brew install krb5 postgresql@15`.
P=$((20000 + RANDOM % 20000)); K=$((P + 1)); B=/opt/homebrew/opt/postgresql@15/bin; S=/opt/homebrew/opt/krb5/sbin; D=$(mktemp -d /tmp/btkrb.XXXX)
cleanup() { $B/pg_ctl -D $D/pg -m immediate stop >/dev/null 2>&1; kill $SERVER 2>/dev/null; rm -rf $D; }
trap cleanup EXIT INT TERM
cat > $D/krb5.conf <<C
[libdefaults]
 default_realm = TEST.LOCAL
 dns_lookup_kdc = false
 dns_lookup_realm = false
 rdns = false
 dns_canonicalize_hostname = false
[realms]
 TEST.LOCAL = {
  kdc = 127.0.0.1:$K
 }
[domain_realm]
 localhost = TEST.LOCAL
C
cat > $D/kdc.conf <<C
[kdcdefaults]
 kdc_listen = 127.0.0.1:$K
 kdc_tcp_listen = 127.0.0.1:$K
[realms]
 TEST.LOCAL = {
  database_name = $D/db
  key_stash_file = $D/stash
 }
C
export KRB5_CONFIG=$D/krb5.conf KRB5_KDC_PROFILE=$D/kdc.conf KRB5CCNAME=FILE:$D/tickets
{ $S/kdb5_util create -s -r TEST.LOCAL -P master && $S/kadmin.local -q "addprinc -pw secret me" && $S/kadmin.local -q "addprinc -randkey postgres/localhost" \
  && $S/kadmin.local -q "ktadd -k $D/keytab postgres/localhost"; } > $D/log 2>&1 || { cat $D/log; exit 1; }
$S/krb5kdc -n > $D/kdc.log 2>&1 & SERVER=$!
sleep 1; echo secret > $D/pw; /usr/bin/kinit --password-file=$D/pw me@TEST.LOCAL || exit 1
LC_ALL=C $B/initdb -D $D/pg -U postgres --no-sync >/dev/null || exit 1
print "local all all trust\nhostnossl all all all gss include_realm=0\nhostssl all me all gss include_realm=0\nhostssl all all all scram-sha-256" > $D/pg/pg_hba.conf
install -m 600 app/testdata/server.key $D/pg/server.key; cp app/testdata/server.pem $D/pg/server.crt
LC_ALL=C $B/pg_ctl -D $D/pg -w -l $D/log -o "-p $P -h 127.0.0.1 -k $D -c ssl=on -c fsync=off -c krb_server_keyfile=$D/keytab" start >/dev/null || { cat $D/log; exit 1; }
$B/psql -q -h $D -p $P -U postgres -c "create role me login; create role other login" postgres || exit 1
export BLOODTABLE_TEST_KERBEROS=$P
"$@"
