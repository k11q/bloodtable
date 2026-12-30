Certificates for tests only. `server.pem` is for `localhost`, is signed by `ca.pem`, and lasts until
2126. They were made with Blood's `tls.cert_ca_p256` and `tls.cert_leaf_p256`.

`ssh_key` is a login key for the SSH server that `check.sh` starts. Nothing else accepts it.

`kerberos.sh COMMAND` runs a command with a Kerberos server and a PostgreSQL of this Mac, such as `blood test bloodtable.kerberos_tests`.
