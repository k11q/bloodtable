# Runs in the container: a cluster of three masters at 27101 to 27103, and at 27111 and 27112 a primary and a replica with two sentinels
# at 27121 and 27122, which have a password of their own. With `inside`, they call each other by an address that only containers have.
host=127.0.0.1
[ "${1:-}" != inside ] || host=$(hostname -i)
start() { port=$1; shift; mkdir -p /tmp/$port; redis-server --port $port --dir /tmp/$port --save "" --maxmemory 40mb --protected-mode no --daemonize yes "$@"; }
# Only this container and its neighbours reach the port that the servers of the cluster use among themselves.
for port in 27101 27102 27103; do start $port --cluster-enabled yes --cluster-bus-port-protected-mode no --cluster-announce-ip $host --requirepass test --masterauth test; done
start 27111 --requirepass test --masterauth test --replica-announce-ip $host
start 27112 --requirepass test --masterauth test --replica-announce-ip $host --replicaof $host 27111
for port in 27121 27122; do
    mkdir -p /tmp/$port
    printf '%s\n' "port $port" "dir /tmp/$port" "protected-mode no" "requirepass guard" "sentinel sentinel-pass guard" "sentinel announce-ip $host" "sentinel monitor mymaster $host 27111 1" \
        "sentinel auth-pass mymaster test" "sentinel down-after-milliseconds mymaster 2000" "sentinel failover-timeout mymaster 5000" > /tmp/$port/conf
    redis-server /tmp/$port/conf --sentinel --daemonize yes
done
export REDISCLI_AUTH=test
until redis-cli -p 27103 ping; do sleep 0.2; done
redis-cli --cluster create $host:27101 $host:27102 $host:27103 --cluster-yes
until redis-cli -p 27101 cluster info | grep -q cluster_state:ok && redis-cli -p 27103 cluster info | grep -q cluster_state:ok; do sleep 0.2; done
until redis-cli -p 27112 info replication | grep -q master_link_status:up; do sleep 0.2; done
until REDISCLI_AUTH=guard redis-cli -p 27121 sentinel replicas mymaster | grep -q 27112; do sleep 0.2; done
echo READY
exec sleep infinity
