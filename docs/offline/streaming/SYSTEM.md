# System Design Document: Real-Time & Offline Recommendation Data Pipeline

## 1. Overview, Goals, Non-Goals & NFRs

### Goal
Ingest high-throughput user data (such as interactions) via a streaming service, transform the data, and load it into both the real-time online recommendation service and the offline training service.

### Non-Goals
* `[TODO]`

### Non-Functional Requirements (Local Laptop Test Scale)
* **Throughput Target:** 100–500 events/sec sustained; 1,000–2,000 events/sec burst for short stress/load tests (roughly 0.1–2 MB/s ingress depending on payload size).
* **End-to-End Latency:**
  * Online/real-time feature path: < 2–5 seconds p99 on a local MacBook Pro.
  * Offline/lakehouse path: < 1–5 minutes batch/micro-batch freshness for local verification.
* **Durability & Delivery Semantics:** At-least-once ingestion into `bronze_interactions` paired with idempotent / deduplicated downstream consumers (e.g., deduplicating by `event_id` in Flink and/or Iceberg upsert/dedup logic) so retries or replays do not corrupt counts or features.
* **Resource & Retention Bounds:**
  * Keep local broker memory and disk tight so Kafka shares laptop RAM/CPU cleanly with Flink, Spark, Redis, and object storage.
  * Use short local retention/offload windows for fast local testing (e.g., 24–72 hours total retention or 1–4 hours local segment retention before S3 offload during test runs) while preserving the `bronze_interactions` + S3 tiered storage design (`local.retention.ms` / `local.retention.bytes` vs. `retention.ms` / `retention.bytes`).

---

## 2. End-to-End Architecture Flow

### 2.1 Ingestion (Gateway & Streaming)

#### Gateway
* `[TODO]`

#### Streaming
A Kubernetes-hosted Kafka cluster manages two topics: `bronze_interactions` and `dead_letter_interactions`.
* **Local Cluster Topology:** 1 broker (in KRaft mode) for minimal laptop overhead, or 3 brokers selectively when testing replication/failover (`replication.factor=3`, `min.insync.replicas=2`).
* **Partitioning & Ordering:**
  * Partition key: `user_id` on `bronze_interactions` (preserving the original key on `dead_letter_interactions`).
  * Ordering guarantee: Per-`user_id` ordering within each partition (not global ordering across all users).
  * Partition count: 6 partitions on `bronze_interactions` (3–6 for lightweight smoke tests; 6 as default local baseline); 3 partitions on `dead_letter_interactions` (or 6 for 1:1 partition parity with `bronze_interactions` to simplify per-user retry ordering).
* **`bronze_interactions`:** Stores raw interaction data received from the API gateway (see *Gateway*) for up to 7 days. Uses tiered storage backed by an S3 bucket to handle overfill and backups. Hard disk limits define retention quotas; when quotas are exceeded due to overfill or TTL expiration, older, inactive segments are offloaded from the topic to S3. A Flink job continuously consumes directly from this topic to transform the data for the Silver table (see *Storage & Data Models* and *Processing & Transformations*).
* **`dead_letter_interactions`:** Captures Kafka messages that fail ingestion into `bronze_interactions`, as well as failures occurring during Bronze-to-Silver or Silver-to-Gold transformations after inline consumer retries are exhausted. Messages in this topic can be retried; if messages continue to fail, they are archived to S3 via an S3 sink connector.

### 2.2 Storage & Data Models

#### Object Storage
Buckets are partitioned by behavior rather than system:
* `/errors`
* `/customer-data`
* `/metrics`

#### Iceberg Table Designs
* **Bronze:** `[TODO]`
* **Silver:** `[TODO]`
* **Gold:** `[TODO]`

### 2.3 Processing & Transformations

#### Transform
* `[TODO]`

### 2.4 Serving & Sink Destinations

#### Load
* `[TODO]`

---

## 3. Cross-Cutting Concerns

### 3.1 Error Handling & Dead Letter Strategy
* **Eligible Failures:** Records that fail schema/validation/ingestion into `bronze_interactions` (at the ingestion/producer boundary) or fail during Bronze-to-Silver or Silver-to-Gold transformations after inline consumer retries are exhausted.
* **DLQ Message Format & Headers:** Preserve the original `key` and `value` intact, and attach headers for:
  * `error.stage` (`ingest` | `bronze_to_silver` | `silver_to_gold`)
  * `error.type` / `error.message` (e.g., deserialization error, transient sink timeout, bad field value)
  * `retry.count` (starts at `0`)
  * `source.topic`, `source.partition`, `source.offset`, and `failed.timestamp`
* **Retry Flow:**
  1. **Inline backoff first:** For transient failures (e.g., brief downstream hiccup), retry a small fixed number of times in-memory/in-consumer with short exponential backoff (e.g., 3 attempts) before writing to `dead_letter_interactions`.
  2. **Bounded DLQ retry loop:** A retry consumer reads `dead_letter_interactions`, checks `retry.count` and error class, waits using backoff (e.g., `10s`, `30s`, `2m` in local testing), increments `retry.count`, and re-publishes to the target processing step/topic if eligible.
  3. **Terminal failure to S3 `/errors`:** Once `retry.count` exceeds `max_retries` (e.g., `3`)—or immediately if classified as non-retryable (e.g., corrupt payload/schema violation)—archive the record to S3 `/errors` via the S3 sink connector.
* **Ordering Caveat on Retries:** Retrying a failed event for a `user_id` later may interleave with subsequent valid events for that user; downstream idempotency and event timestamps handle out-of-order replays.

### 3.2 Observability, Monitoring & Alerting
* Metrics are exposed via Prometheus, visualized with Grafana, and stored in the `/metrics` bucket.
* Additional alerting/logging details: `[TODO]`

### 3.3 Security, Auth & Compliance
* `[TODO]`
