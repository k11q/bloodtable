# Starts Neo4j with and without TLS on the same port. It wants to own its key file.
install -d -o neo4j /tmp/tls && install -o neo4j -m 600 /testdata/server.key /testdata/server.pem /tmp/tls/
export NEO4J_server_bolt_tls__level=OPTIONAL NEO4J_dbms_ssl_policy_bolt_enabled=true NEO4J_dbms_ssl_policy_bolt_base__directory=/tmp/tls
export NEO4J_dbms_ssl_policy_bolt_private__key=server.key NEO4J_dbms_ssl_policy_bolt_public__certificate=server.pem NEO4J_dbms_ssl_policy_bolt_client__auth=NONE
export NEO4J_server_memory_heap_initial__size=512m NEO4J_server_memory_heap_max__size=512m NEO4J_server_memory_pagecache_size=128m
# Only Bolt is needed, and nothing is told to Neo4j.
export NEO4J_server_http_enabled=false NEO4J_dbms_usage__report_enabled=false
exec tini -g -- /startup/docker-entrypoint.sh neo4j
