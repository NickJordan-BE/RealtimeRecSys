start-dev-cluster:
    chmod +x ./scripts/start-dev-kind-cluster.sh
    ./scripts/start-dev-kind-cluster.sh

stop-dev-cluster:
    kind delete cluster --name realtime-recsys-dev

bootstrap-kafka-dev-cluster:
    chmod +x ./scripts/kafka/k8s-kafka-bootstrap.sh
    ./scripts/kafka/k8s-kafka-bootstrap.sh 

init-minio-server:    
    docker run -dt \
      -p 9000:9000 -p 9001:9001 \
      -v "$HOME/Desktop/PersonalProject/RealtimeRecSys/data/minio:/mnt/data" \
      -v "$HOME/minio/minio.license:/minio.license" \
      --name "minio-server" \
      quay.io/minio/aistor/minio:latest minio server /mnt/data \
      --license /minio.license

    docker logs minio-server

stop-minio-server:
    docker stop minio-server
    docker remove minio-server

connect-minio-server:
    mc alias set myminio http://localhost:9000 minioadmin minioadmin

init-dev-cluster:
    just start-dev-cluster
    just bootstrap-kafka-dev-cluster
    just init-minio-server

start-compose-kafka-cluster:
    docker compose --file kafka/docker-compose.yaml up

stop-compose-kafka-cluster:
    docker compose --file kafka/docker-compose.yaml down 

init-compose-kafka-topics:
    chmod +x ./scripts/kafka/init-kafka-topics.sh
    ./scripts/kafka/init-kafka-topics.sh

uuidgen:
    uuidgen | tr '[:upper:]' '[:lower:]'
