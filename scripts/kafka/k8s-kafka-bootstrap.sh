#!/bin/bash
set -euo pipefail

# install strimzi operator
echo "Installing Strimzi Operator..."
if kubectl get pods -n kafka | grep -q strimzi-cluster-operator;  then
    echo "Strimzi Operator is already installed!"
else
    helm install strimzi-cluster-operator --namespace kafka oci://quay.io/strimzi-helm/strimzi-kafka-operator
    echo "Waiting for operator..."
    sleep 100s
fi

echo "Initializing Kafka Cluster..."
if kubectl get pods -n kafka | grep -q dev-broker;  then
    echo "Kafka Cluster is already initialized!"
else
    kubectl apply -f ./kafka/k8s/strimzi/kafka-cluster.yaml -n kafka
    echo "Waiting for Kafka Cluster..."
    sleep 100s
fi

echo "Creating Kafka Topics..."
if kubectl get pods -n kafka | grep -q entity-operator;  then
    echo "Kafka Topics already created!"
else
    kubectl apply -f ./kafka/k8s/strimzi/kafka-topics.yaml -n kafka
    echo "Waiting for Topics..."
    sleep 60s
fi

echo "Starting Kafka UI..."
if kubectl get pods -n kafka | grep -q kafka-ui;  then
    echo "Kafka UI already installed!"
else
    kubectl apply -f ./kafka/k8s/strimzi/kafka-ui.yaml -n kafka 
    echo "Waiting for Kafka UI..."
    sleep 90s
fi

echo "Port-forwarding Kafka UI to port 8080..."
kubectl port-forward deployment/kafka-ui 8080:8080 -n kafka
