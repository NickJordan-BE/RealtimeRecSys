start-dev-cluster:
    chmod +x ./scripts/start-dev-kind-cluster.sh
    ./scripts/start-dev-kind-cluster.sh

stop-dev-cluster:
    kind delete cluster --name realtime-recsys-dev

bootstrap-kafka-dev-cluster:
    chmod +x ./scripts/kafka/k8s-kafka-bootstrap.sh
    ./scripts/kafka/k8s-kafka-bootstrap.sh 

init-dev-cluster:
    just start-dev-cluster
    just bootstrap-kafka-dev-cluster

start-compose-kafka-cluster:
    docker compose --file kafka/docker-compose.yaml up

stop-compose-kafka-cluster:
    docker compose --file kafka/docker-compose.yaml down 

init-compose-kafka-topics:
    chmod +x ./scripts/kafka/init-kafka-topics.sh
    ./scripts/kafka/init-kafka-topics.sh

uuidgen:
    uuidgen | tr '[:upper:]' '[:lower:]'