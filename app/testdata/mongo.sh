# Runs in the container: a replica set of one server, with TLS and a password.
cat /certs/server.pem /certs/server.key > /tmp/both.pem
echo bW9uZ290ZXN0a2V5 > /tmp/key
chmod 600 /tmp/key /tmp/both.pem
mongod --bind_ip_all --replSet test --keyFile /tmp/key --tlsMode allowTLS --tlsCertificateKeyFile /tmp/both.pem --tlsCAFile /certs/ca.pem \
    --tlsAllowConnectionsWithoutCertificates --wiredTigerCacheSizeGB 0.25 --setParameter enableTestCommands=1 > /tmp/log 2>&1 &
shell() { mongosh --quiet "$@"; }
until shell --eval 'rs.initiate({_id: "test", members: [{_id: 0, host: "localhost:27017"}]})'; do sleep 0.3; done
until shell admin --eval 'db.createUser({user: "root", pwd: "te:st/@é", roles: ["root"]})'; do sleep 0.3; done
echo READY
wait
