#!/bin/bash
set -euo pipefail

# install strimzi operator
echo "Installing Strimzi Operator..."
helm install strimzi-cluster-operator --namespace kafka oci://quay.io/strimzi-helm/strimzi-kafka-operator  

echo "Waiting for operator to start..."
sleep 15s

# start kafka cluster
echo "Waiting for operator to start..."
kubectl apply -f ../kafka/k8s/strimzi/kafka-cluster.yaml -n kafka

echo "Waiting for kafka cluster..."
sleep 30s

# Apply kafka topics
echo "Creating kafka topics..."
kubectl apply -f ../kafka/k8s/strimzi/kafka-topics.yaml -n kafka

# Start Kafku UI
echo "Starting Kafka UI..."
KAFKA_UI=$(kubectl apply -f ../kafka/k8s/strimzi/kafka-ui.yaml -n kafka -o jsonpath='{.metadata.name}')

# # TODO: Add auto port forward
# echo "Port-forwarding Kafka UI to port 8080..."
# kubectl port-forward  8080:8080 -n kafka
