# Runs in the container: a replica set of two servers with data, at 27131 and 27132, and one that only votes. With `inside`, they call each
# other by an address that only containers have.
host=127.0.0.1
[ "${1:-}" != inside ] || host=$(hostname -i)
for port in 27131 27132 27133; do
    mkdir -p /tmp/$port
    mongod --port $port --dbpath /tmp/$port --bind_ip_all --replSet several --wiredTigerCacheSizeGB 0.25 --oplogSize 50 > /tmp/$port/log 2>&1 &
done
shell() { mongosh --quiet "$@"; }
until shell --port 27131 --eval "rs.initiate({_id: 'several', settings: {electionTimeoutMillis: 2000}, members: [{_id: 0, host: '$host:27131', priority: 2}, {_id: 1, host: '$host:27132'}, {_id: 2, host: '$host:27133', arbiterOnly: true}]})"; do sleep 0.3; done
until shell --port 27131 --eval 'if (!db.hello().isWritablePrimary) quit(1)'; do sleep 0.3; done
until shell --port 27132 --eval 'if (!db.hello().secondary) quit(1)'; do sleep 0.3; done
echo READY
wait
