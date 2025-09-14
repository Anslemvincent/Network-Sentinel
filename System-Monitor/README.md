# Network Infrastructure Monitoring Smart Contract

## Overview

A comprehensive blockchain-based system for monitoring network node performance, tracking metrics, managing alerts, and maintaining infrastructure health scores. This smart contract enables real-time monitoring of network nodes with automated alerting when performance thresholds are exceeded.

## Features

- **Node Registration**: Register and manage network nodes with detailed information
- **Performance Monitoring**: Track comprehensive metrics including latency, packet loss, bandwidth, CPU, memory, and uptime
- **Threshold Management**: Configure customizable performance thresholds for each node
- **Alert System**: Automated alert generation when thresholds are exceeded
- **Health Scoring**: Calculate node health scores based on current performance metrics
- **Historical Data**: Store and retrieve historical performance metrics
- **System Analytics**: Comprehensive system health summaries and statistics

## Contract Architecture

### Data Structures

#### Network Node Registry
- Node identifier (64 character string)
- Display name (128 character string)
- Network IP address (45 character string)
- Operational status (16 character string)
- Registration timestamp
- Last status update timestamp

#### Performance Metrics
- Network latency (milliseconds)
- Packet loss percentage
- Bandwidth (megabits per second)
- CPU utilization percentage
- Memory utilization percentage
- System uptime (seconds)

#### Alert System
- Alert sequence ID
- Affected node ID
- Alert category
- Alert severity level
- Alert description
- Creation timestamp
- Resolution status
- Resolution timestamp

## Error Codes

- `ERR-UNAUTHORIZED-ACCESS (100)`: Unauthorized access attempt
- `ERR-INVALID-METRIC-DATA (101)`: Invalid metric data provided
- `ERR-NETWORK-NODE-NOT-FOUND (102)`: Network node not found
- `ERR-INVALID-THRESHOLD-VALUES (103)`: Invalid threshold values
- `ERR-PERFORMANCE-ALERT-NOT-FOUND (104)`: Performance alert not found
- `ERR-DUPLICATE-NODE-ID (105)`: Duplicate node ID

## Public Functions

### Node Management

#### `register-network-node`
Register a new network node for monitoring.

**Parameters:**
- `node-identifier`: Unique identifier for the node (string-ascii 64)
- `display-name`: Human-readable name for the node (string-ascii 128)
- `network-ip-address`: IP address of the node (string-ascii 45)

**Returns:** Node identifier on success

**Requirements:** Administrator access

#### `modify-node-operational-status`
Update the operational status of a registered node.

**Parameters:**
- `node-identifier`: Node to update (string-ascii 64)
- `new-operational-status`: New status (string-ascii 16)

**Returns:** Boolean success indicator

**Requirements:** Administrator access, node must exist

#### `deregister-network-node`
Remove a network node from monitoring.

**Parameters:**
- `node-identifier`: Node to remove (string-ascii 64)

**Returns:** Boolean success indicator

**Requirements:** Administrator access, node must exist

### Performance Monitoring

#### `submit-node-performance-metrics`
Record performance metrics for a specific node.

**Parameters:**
- `node-identifier`: Target node (string-ascii 64)
- `network-latency-milliseconds`: Network latency in milliseconds (uint)
- `packet-loss-percentage`: Packet loss percentage (0-100) (uint)
- `bandwidth-megabits-per-second`: Bandwidth in Mbps (uint)
- `cpu-utilization-percentage`: CPU utilization (0-100) (uint)
- `memory-utilization-percentage`: Memory utilization (0-100) (uint)
- `system-uptime-seconds`: System uptime in seconds (uint)

**Returns:** Timestamp of the recorded metrics

**Requirements:** Administrator access, valid node, valid metric ranges

#### `configure-node-performance-thresholds`
Set performance thresholds for alert generation.

**Parameters:**
- `node-identifier`: Target node (string-ascii 64)
- `maximum-latency-threshold`: Maximum acceptable latency (uint)
- `maximum-packet-loss-threshold`: Maximum acceptable packet loss percentage (uint)
- `minimum-bandwidth-threshold`: Minimum acceptable bandwidth (uint)
- `maximum-cpu-utilization-threshold`: Maximum acceptable CPU utilization (uint)
- `maximum-memory-utilization-threshold`: Maximum acceptable memory utilization (uint)
- `minimum-uptime-threshold`: Minimum acceptable uptime (uint)

**Returns:** Boolean success indicator

**Requirements:** Administrator access, valid node, valid threshold values

### Alert Management

#### `resolve-performance-alert`
Mark a performance alert as resolved.

**Parameters:**
- `alert-sequence-id`: Alert to resolve (uint)

**Returns:** Boolean success indicator

**Requirements:** Administrator access, alert must exist and be unresolved

### Analytics and Reporting

#### `calculate-node-health-score`
Calculate a health score for a node based on current metrics and thresholds.

**Parameters:**
- `node-identifier`: Target node (string-ascii 64)

**Returns:** Health score (0-100)

**Requirements:** Node must exist with current metrics and configured thresholds

#### `count-active-node-alerts`
Count the number of active (unresolved) alerts for a specific node.

**Parameters:**
- `node-identifier`: Target node (string-ascii 64)

**Returns:** Number of active alerts

**Requirements:** Node must exist

#### `get-comprehensive-system-health-summary`
Get a comprehensive overview of system health.

**Returns:** System health summary including:
- Total registered nodes
- Total generated alerts
- Currently active alerts
- System health percentage
- Overall system status

#### `get-node-alert-history`
Retrieve the alert history for a specific node.

**Parameters:**
- `node-identifier`: Target node (string-ascii 64)

**Returns:** List of alert IDs for the node

**Requirements:** Node must exist

### Bulk Operations

#### `bulk-update-multiple-nodes-status`
Update the operational status of multiple nodes simultaneously.

**Parameters:**
- `node-list`: List of node identifiers (list 10 string-ascii 64)
- `new-operational-status`: New status for all nodes (string-ascii 16)

**Returns:** Update summary with success count

**Requirements:** Administrator access

### Historical Data

#### `get-node-metrics-within-timeframe`
Retrieve historical metrics for a node within a specified time range.

**Parameters:**
- `node-identifier`: Target node (string-ascii 64)
- `start-timestamp`: Start of time range (uint)
- `end-timestamp`: End of time range (uint)

**Returns:** Collection of metrics within the timeframe

**Requirements:** Node must exist, valid time range

#### `calculate-node-average-metrics`
Calculate average performance metrics over a specified time period.

**Parameters:**
- `node-identifier`: Target node (string-ascii 64)
- `time-range-seconds`: Time range for calculation (uint)

**Returns:** Average metrics summary

**Requirements:** Node must exist

## Read-Only Functions

### `get-network-node-details`
Retrieve detailed information about a registered node.

### `get-current-node-metrics`
Get the latest performance metrics for a node.

### `get-historical-node-metrics`
Retrieve performance metrics at a specific timestamp.

### `get-node-threshold-configuration`
Get the configured performance thresholds for a node.

### `get-performance-alert-details`
Retrieve detailed information about a specific alert.

### `get-monitoring-system-statistics`
Get overall system statistics including node count and alert totals.

### `verify-administrator-access`
Check if a principal has administrator access.

## Usage Examples

### Registering a Node
```clarity
(register-network-node "web-server-01" "Web Server 01" "192.168.1.10")
```

### Setting Performance Thresholds
```clarity
(configure-node-performance-thresholds 
  "web-server-01" 
  u100   ;; max latency (ms)
  u5     ;; max packet loss (%)
  u1000  ;; min bandwidth (Mbps)
  u80    ;; max CPU utilization (%)
  u90    ;; max memory utilization (%)
  u3600  ;; min uptime (seconds)
)
```

### Recording Performance Metrics
```clarity
(submit-node-performance-metrics 
  "web-server-01"
  u45    ;; latency
  u2     ;; packet loss
  u1500  ;; bandwidth
  u65    ;; CPU utilization
  u75    ;; memory utilization
  u7200  ;; uptime
)
```

## Security Features

- **Access Control**: All administrative functions require administrator authorization
- **Input Validation**: Comprehensive validation of all input parameters
- **Data Integrity**: Ensures data consistency across all operations
- **Error Handling**: Detailed error codes for troubleshooting

## Limitations

- Maximum of 10 nodes can be updated simultaneously in bulk operations
- Alert history is limited to 30 entries per node
- Historical metrics collection is limited to 10 data points per query
- Time range calculations use a maximum of 10 sample points

## Contract Administration

The contract administrator is set to the transaction sender who deploys the contract. Only the administrator can:
- Register and deregister nodes
- Update node operational status
- Configure performance thresholds
- Submit performance metrics
- Resolve alerts
- Perform bulk operations

## Health Scoring Algorithm

Node health scores are calculated based on five key metrics:
- Network latency (20 points max)
- Packet loss (20 points max)
- Bandwidth (20 points max)
- CPU utilization (20 points max)
- Memory utilization (20 points max)

Total possible score: 100 points

## Alert Categories

- **high-network-latency**: Critical severity
- **excessive-packet-loss**: Critical severity
- **insufficient-bandwidth**: Warning severity
- **high-cpu-utilization**: Warning severity
- **high-memory-utilization**: Warning severity
- **insufficient-uptime**: Warning severity

## System Status Definitions

- **healthy**: System health >= 80%
- **warning**: System health 50-79%
- **critical**: System health < 50%
- **no-nodes-registered**: No nodes in the system