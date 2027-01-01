# Runs in the container: Trino with the catalogs `tpch`, which makes up its rows, and `memory`. At 8443 it wants the user `ann` with the
# password `s3cret`. Its own settings are for a large server.
cp -r /etc/trino /tmp/etc && cd /tmp/etc
rm -f catalog/* && echo connector.name=tpch > catalog/tpch.properties
printf '%s\n' connector.name=memory memory.max-data-per-node=128MB > catalog/memory.properties
cat /testdata/server.key /testdata/server.pem > server.pem
echo 'ann:$2y$10$t1c1tzIhdd1VFcOdqPVPo.JoDcla7lmCxfBzzd7OZV26wEUjWxrb.' > users
printf '%s\n' password-authenticator.name=file file.password-file=/tmp/etc/users > password-authenticator.properties
printf '%s\n' node.environment=test node.data-dir=/tmp/data > node.properties
printf '%s\n' coordinator=true node-scheduler.include-coordinator=true discovery.uri=http://localhost:8080 catalog.management=static \
    http-server.http.port=8080 http-server.https.enabled=true http-server.https.port=8443 http-server.https.keystore.path=/tmp/etc/server.pem \
    http-server.authentication.type=PASSWORD http-server.authentication.allow-insecure-over-http=true \
    internal-communication.shared-secret=only-for-tests > config.properties
printf '%s\n' -Xmx1g -XX:MaxDirectMemorySize=256M >> jvm.config
exec /usr/lib/trino/bin/launcher run --etc-dir /tmp/etc
