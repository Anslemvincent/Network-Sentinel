;; Network Infrastructure Monitoring Smart Contract
;; A comprehensive blockchain-based system for monitoring network node performance,
;; tracking metrics, managing alerts, and maintaining infrastructure health scores.
;; Enables real-time monitoring of network nodes with automated alerting when
;; performance thresholds are exceeded.

;; Error constants
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-INVALID-METRIC-DATA (err u101))
(define-constant ERR-NETWORK-NODE-NOT-FOUND (err u102))
(define-constant ERR-INVALID-THRESHOLD-VALUES (err u103))
(define-constant ERR-PERFORMANCE-ALERT-NOT-FOUND (err u104))
(define-constant ERR-DUPLICATE-NODE-ID (err u105))

;; Contract authorization
(define-constant contract-administrator tx-sender)

;; Network node registry with comprehensive node information
(define-map registered-network-nodes
  { node-identifier: (string-ascii 64) }
  {
    display-name: (string-ascii 128),
    network-ip-address: (string-ascii 45),
    operational-status: (string-ascii 16),
    registration-timestamp: uint,
    last-status-update: uint
  }
)

;; Performance metrics storage with timestamped data points
(define-map node-performance-data
  { node-identifier: (string-ascii 64), measurement-timestamp: uint }
  {
    network-latency-milliseconds: uint,
    packet-loss-percentage: uint,
    bandwidth-megabits-per-second: uint,
    cpu-utilization-percentage: uint,
    memory-utilization-percentage: uint,
    system-uptime-seconds: uint
  }
)

;; Performance threshold configuration for each node
(define-map node-performance-thresholds
  { node-identifier: (string-ascii 64) }
  {
    maximum-latency-threshold: uint,
    maximum-packet-loss-threshold: uint,
    minimum-bandwidth-threshold: uint,
    maximum-cpu-utilization-threshold: uint,
    maximum-memory-utilization-threshold: uint,
    minimum-uptime-threshold: uint
  }
)

;; Alert management system with detailed alert information
(define-map system-performance-alerts
  { alert-sequence-id: uint }
  {
    affected-node-id: (string-ascii 64),
    alert-category: (string-ascii 32),
    alert-severity-level: (string-ascii 16),
    alert-description-message: (string-ascii 256),
    alert-creation-timestamp: uint,
    alert-resolution-status: bool,
    resolution-timestamp: (optional uint)
  }
)

;; System state tracking variables
(define-data-var next-available-alert-id uint u1)
(define-data-var total-registered-nodes uint u0)
(define-data-var total-generated-alerts uint u0)

;; Node information retrieval function
(define-read-only (get-network-node-details (node-identifier (string-ascii 64)))
  (map-get? registered-network-nodes { node-identifier: node-identifier })
)

;; Latest metrics retrieval for a specific node
(define-read-only (get-current-node-metrics (node-identifier (string-ascii 64)))
  (let ((current-block-height stacks-block-height))
    (map-get? node-performance-data { node-identifier: node-identifier, measurement-timestamp: current-block-height })
  )
)

;; Historical metrics retrieval at specific timestamp
(define-read-only (get-historical-node-metrics (node-identifier (string-ascii 64)) (measurement-timestamp uint))
  (map-get? node-performance-data { node-identifier: node-identifier, measurement-timestamp: measurement-timestamp })
)

;; Threshold configuration retrieval
(define-read-only (get-node-threshold-configuration (node-identifier (string-ascii 64)))
  (map-get? node-performance-thresholds { node-identifier: node-identifier })
)

;; Alert information retrieval
(define-read-only (get-performance-alert-details (alert-sequence-id uint))
  (map-get? system-performance-alerts { alert-sequence-id: alert-sequence-id })
)

;; System statistics overview
(define-read-only (get-monitoring-system-statistics)
  {
    total-registered-nodes: (var-get total-registered-nodes),
    total-generated-alerts: (var-get total-generated-alerts),
    next-available-alert-id: (var-get next-available-alert-id)
  }
)

;; Authorization check for administrative functions
(define-read-only (verify-administrator-access (requesting-principal principal))
  (is-eq requesting-principal contract-administrator)
)

;; Private helper function to create new performance alerts
(define-private (generate-performance-alert 
    (affected-node-id (string-ascii 64)) 
    (alert-category (string-ascii 32)) 
    (alert-severity-level (string-ascii 16)) 
    (alert-description-message (string-ascii 256)))
  (let ((new-alert-id (var-get next-available-alert-id))
        (current-block-height stacks-block-height))
    (begin
      (map-set system-performance-alerts
        { alert-sequence-id: new-alert-id }
        {
          affected-node-id: affected-node-id,
          alert-category: alert-category,
          alert-severity-level: alert-severity-level,
          alert-description-message: alert-description-message,
          alert-creation-timestamp: current-block-height,
          alert-resolution-status: false,
          resolution-timestamp: none
        }
      )
      (var-set next-available-alert-id (+ new-alert-id u1))
      (var-set total-generated-alerts (+ (var-get total-generated-alerts) u1))
      (ok new-alert-id)
    )
  )
)

;; Private helper function to validate metrics against thresholds
(define-private (validate-performance-thresholds 
    (node-identifier (string-ascii 64)) 
    (current-metrics {
      network-latency-milliseconds: uint,
      packet-loss-percentage: uint,
      bandwidth-megabits-per-second: uint,
      cpu-utilization-percentage: uint,
      memory-utilization-percentage: uint,
      system-uptime-seconds: uint
    }))
  (let ((threshold-config (unwrap! (get-node-threshold-configuration node-identifier) (err u0))))
    (begin
      ;; Validate network latency threshold
      (if (> (get network-latency-milliseconds current-metrics) (get maximum-latency-threshold threshold-config))
        (begin 
          (unwrap-panic (generate-performance-alert node-identifier "high-network-latency" "critical" 
            "Network latency has exceeded the configured threshold"))
          u0)
        u0)
      
      ;; Validate packet loss threshold
      (if (> (get packet-loss-percentage current-metrics) (get maximum-packet-loss-threshold threshold-config))
        (begin
          (unwrap-panic (generate-performance-alert node-identifier "excessive-packet-loss" "critical"
            "Packet loss percentage has exceeded the configured threshold"))
          u0)
        u0)
      
      ;; Validate bandwidth threshold
      (if (< (get bandwidth-megabits-per-second current-metrics) (get minimum-bandwidth-threshold threshold-config))
        (begin
          (unwrap-panic (generate-performance-alert node-identifier "insufficient-bandwidth" "warning"
            "Network bandwidth has fallen below the minimum threshold"))
          u0)
        u0)
      
      ;; Validate CPU utilization threshold
      (if (> (get cpu-utilization-percentage current-metrics) (get maximum-cpu-utilization-threshold threshold-config))
        (begin
          (unwrap-panic (generate-performance-alert node-identifier "high-cpu-utilization" "warning"
            "CPU utilization has exceeded the configured threshold"))
          u0)
        u0)
      
      ;; Validate memory utilization threshold
      (if (> (get memory-utilization-percentage current-metrics) (get maximum-memory-utilization-threshold threshold-config))
        (begin
          (unwrap-panic (generate-performance-alert node-identifier "high-memory-utilization" "warning"
            "Memory utilization has exceeded the configured threshold"))
          u0)
        u0)
      
      ;; Validate system uptime threshold
      (if (< (get system-uptime-seconds current-metrics) (get minimum-uptime-threshold threshold-config))
        (begin
          (unwrap-panic (generate-performance-alert node-identifier "insufficient-uptime" "warning"
            "System uptime has fallen below the minimum threshold"))
          u0)
        u0)
      
      (ok true)
    )
  )
)

;; Public function to register a new network node
(define-public (register-network-node 
    (node-identifier (string-ascii 64)) 
    (display-name (string-ascii 128)) 
    (network-ip-address (string-ascii 45)))
  (let ((current-block-height stacks-block-height))
    (begin
      (asserts! (verify-administrator-access tx-sender) ERR-UNAUTHORIZED-ACCESS)
      (asserts! (> (len node-identifier) u0) ERR-INVALID-METRIC-DATA)
      (asserts! (> (len display-name) u0) ERR-INVALID-METRIC-DATA)
      (asserts! (> (len network-ip-address) u0) ERR-INVALID-METRIC-DATA)
      (asserts! (is-none (get-network-node-details node-identifier)) ERR-DUPLICATE-NODE-ID)
      
      (map-set registered-network-nodes
        { node-identifier: node-identifier }
        {
          display-name: display-name,
          network-ip-address: network-ip-address,
          operational-status: "active",
          registration-timestamp: current-block-height,
          last-status-update: current-block-height
        }
      )
      (var-set total-registered-nodes (+ (var-get total-registered-nodes) u1))
      (ok node-identifier)
    )
  )
)

;; Public function to update node operational status
(define-public (modify-node-operational-status 
    (node-identifier (string-ascii 64)) 
    (new-operational-status (string-ascii 16)))
  (let ((current-block-height stacks-block-height))
    (begin
      (asserts! (verify-administrator-access tx-sender) ERR-UNAUTHORIZED-ACCESS)
      (asserts! (> (len node-identifier) u0) ERR-INVALID-METRIC-DATA)
      (asserts! (> (len new-operational-status) u0) ERR-INVALID-METRIC-DATA)
      
      (let ((existing-node-info (unwrap! (get-network-node-details node-identifier) ERR-NETWORK-NODE-NOT-FOUND)))
        (begin
          (map-set registered-network-nodes
            { node-identifier: node-identifier }
            {
              display-name: (get display-name existing-node-info),
              network-ip-address: (get network-ip-address existing-node-info),
              operational-status: new-operational-status,
              registration-timestamp: (get registration-timestamp existing-node-info),
              last-status-update: current-block-height
            }
          )
          (ok true)
        )
      )
    )
  )
)

;; Public function to configure performance thresholds for a node
(define-public (configure-node-performance-thresholds 
    (node-identifier (string-ascii 64))
    (maximum-latency-threshold uint) 
    (maximum-packet-loss-threshold uint) 
    (minimum-bandwidth-threshold uint)
    (maximum-cpu-utilization-threshold uint) 
    (maximum-memory-utilization-threshold uint) 
    (minimum-uptime-threshold uint))
  (begin
    (asserts! (verify-administrator-access tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-some (get-network-node-details node-identifier)) ERR-NETWORK-NODE-NOT-FOUND)
    (asserts! (and (<= maximum-packet-loss-threshold u100) 
                   (<= maximum-cpu-utilization-threshold u100)
                   (<= maximum-memory-utilization-threshold u100)) ERR-INVALID-THRESHOLD-VALUES)
    (asserts! (> maximum-latency-threshold u0) ERR-INVALID-THRESHOLD-VALUES)
    (asserts! (> minimum-bandwidth-threshold u0) ERR-INVALID-THRESHOLD-VALUES)
    (asserts! (> minimum-uptime-threshold u0) ERR-INVALID-THRESHOLD-VALUES)
    
    (map-set node-performance-thresholds
      { node-identifier: node-identifier }
      {
        maximum-latency-threshold: maximum-latency-threshold,
        maximum-packet-loss-threshold: maximum-packet-loss-threshold,
        minimum-bandwidth-threshold: minimum-bandwidth-threshold,
        maximum-cpu-utilization-threshold: maximum-cpu-utilization-threshold,
        maximum-memory-utilization-threshold: maximum-memory-utilization-threshold,
        minimum-uptime-threshold: minimum-uptime-threshold
      }
    )
    (ok true)
  )
)

;; Public function to record performance metrics for a node
(define-public (submit-node-performance-metrics 
    (node-identifier (string-ascii 64))
    (network-latency-milliseconds uint) 
    (packet-loss-percentage uint) 
    (bandwidth-megabits-per-second uint)
    (cpu-utilization-percentage uint) 
    (memory-utilization-percentage uint) 
    (system-uptime-seconds uint))
  (let ((current-block-height stacks-block-height)
        (performance-metrics {
          network-latency-milliseconds: network-latency-milliseconds,
          packet-loss-percentage: packet-loss-percentage,
          bandwidth-megabits-per-second: bandwidth-megabits-per-second,
          cpu-utilization-percentage: cpu-utilization-percentage,
          memory-utilization-percentage: memory-utilization-percentage,
          system-uptime-seconds: system-uptime-seconds
        }))
    (begin
      (asserts! (verify-administrator-access tx-sender) ERR-UNAUTHORIZED-ACCESS)
      (asserts! (is-some (get-network-node-details node-identifier)) ERR-NETWORK-NODE-NOT-FOUND)
      (asserts! (and (<= packet-loss-percentage u100)
                     (<= cpu-utilization-percentage u100)
                     (<= memory-utilization-percentage u100)) ERR-INVALID-METRIC-DATA)
      
      (map-set node-performance-data
        { node-identifier: node-identifier, measurement-timestamp: current-block-height }
        performance-metrics
      )
      
      ;; Validate against thresholds and generate alerts if necessary
      (if (is-some (get-node-threshold-configuration node-identifier))
        (try! (validate-performance-thresholds node-identifier performance-metrics))
        true)
      
      (ok current-block-height)
    )
  )
)

;; Public function to resolve an existing alert
(define-public (resolve-performance-alert (alert-sequence-id uint))
  (let ((existing-alert-info (unwrap! (get-performance-alert-details alert-sequence-id) ERR-PERFORMANCE-ALERT-NOT-FOUND))
        (current-block-height stacks-block-height))
    (begin
      (asserts! (verify-administrator-access tx-sender) ERR-UNAUTHORIZED-ACCESS)
      (asserts! (is-eq (get alert-resolution-status existing-alert-info) false) ERR-PERFORMANCE-ALERT-NOT-FOUND)
      
      (map-set system-performance-alerts
        { alert-sequence-id: alert-sequence-id }
        (merge existing-alert-info {
          alert-resolution-status: true,
          resolution-timestamp: (some current-block-height)
        })
      )
      (ok true)
    )
  )
)

;; Public function to remove a network node from monitoring
(define-public (deregister-network-node (node-identifier (string-ascii 64)))
  (begin
    (asserts! (verify-administrator-access tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-some (get-network-node-details node-identifier)) ERR-NETWORK-NODE-NOT-FOUND)
    
    (map-delete registered-network-nodes { node-identifier: node-identifier })
    (map-delete node-performance-thresholds { node-identifier: node-identifier })
    (var-set total-registered-nodes (- (var-get total-registered-nodes) u1))
    (ok true)
  )
)

;; Public function to calculate node health score based on current metrics
(define-public (calculate-node-health-score (node-identifier (string-ascii 64)))
  (let ((current-performance-metrics (unwrap! (get-current-node-metrics node-identifier) ERR-NETWORK-NODE-NOT-FOUND))
        (threshold-configuration (unwrap! (get-node-threshold-configuration node-identifier) ERR-NETWORK-NODE-NOT-FOUND)))
    (let ((latency-health-score (if (<= (get network-latency-milliseconds current-performance-metrics) 
          (get maximum-latency-threshold threshold-configuration)) u20 u0))
          (packet-loss-health-score (if (<= (get packet-loss-percentage current-performance-metrics) 
            (get maximum-packet-loss-threshold threshold-configuration)) u20 u0))
          (bandwidth-health-score (if (>= (get bandwidth-megabits-per-second current-performance-metrics) 
            (get minimum-bandwidth-threshold threshold-configuration)) u20 u0))
          (cpu-health-score (if (<= (get cpu-utilization-percentage current-performance-metrics) 
            (get maximum-cpu-utilization-threshold threshold-configuration)) u20 u0))
          (memory-health-score (if (<= (get memory-utilization-percentage current-performance-metrics) 
            (get maximum-memory-utilization-threshold threshold-configuration)) u20 u0)))
      (ok (+ latency-health-score packet-loss-health-score bandwidth-health-score cpu-health-score memory-health-score))
    )
  )
)

;; Public function to count active alerts for a specific node
(define-public (count-active-node-alerts (node-identifier (string-ascii 64)))
  (begin
    (asserts! (is-some (get-network-node-details node-identifier)) ERR-NETWORK-NODE-NOT-FOUND)
    (ok (fold count-unresolved-node-alerts 
         (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10 u11 u12 u13 u14 u15 u16 u17 u18 u19 u20) 
         { node-identifier: node-identifier, active-alert-count: u0 }))
  )
)

;; Private helper function to count unresolved alerts for a node
(define-private (count-unresolved-node-alerts 
    (alert-sequence-id uint) 
    (accumulator { node-identifier: (string-ascii 64), active-alert-count: uint }))
  (let ((alert-details (map-get? system-performance-alerts { alert-sequence-id: alert-sequence-id })))
    (match alert-details
      alert-info (if (and (is-eq (get affected-node-id alert-info) (get node-identifier accumulator))
                     (is-eq (get alert-resolution-status alert-info) false))
              (merge accumulator { active-alert-count: (+ (get active-alert-count accumulator) u1) })
              accumulator)
      accumulator)
  )
)

;; Public function to retrieve historical metrics for a node within a time range
(define-public (get-node-metrics-within-timeframe 
    (node-identifier (string-ascii 64)) 
    (start-timestamp uint) 
    (end-timestamp uint))
  (begin
    (asserts! (is-some (get-network-node-details node-identifier)) ERR-NETWORK-NODE-NOT-FOUND)
    (asserts! (> end-timestamp start-timestamp) ERR-INVALID-METRIC-DATA)
    (ok (fold collect-metrics-within-timeframe 
         (list start-timestamp (+ start-timestamp u300) (+ start-timestamp u600) (+ start-timestamp u900) 
               (+ start-timestamp u1200) (+ start-timestamp u1500) (+ start-timestamp u1800) (+ start-timestamp u2100))
         { node-identifier: node-identifier, collected-metrics: (list), end-timestamp: end-timestamp }))
  )
)

;; Private helper function to collect metrics within a specified time range
(define-private (collect-metrics-within-timeframe 
    (measurement-timestamp uint) 
    (accumulator { 
      node-identifier: (string-ascii 64), 
      collected-metrics: (list 10 (optional {
        network-latency-milliseconds: uint, 
        packet-loss-percentage: uint, 
        bandwidth-megabits-per-second: uint,
        cpu-utilization-percentage: uint, 
        memory-utilization-percentage: uint, 
        system-uptime-seconds: uint
      })), 
      end-timestamp: uint 
    }))
  (if (<= measurement-timestamp (get end-timestamp accumulator))
    (let ((metrics-at-timestamp (map-get? node-performance-data 
          { node-identifier: (get node-identifier accumulator), measurement-timestamp: measurement-timestamp })))
      (merge accumulator { 
        collected-metrics: (unwrap-panic (as-max-len? 
          (append (get collected-metrics accumulator) metrics-at-timestamp) u10))
      }))
    accumulator)
)

;; Public function to get comprehensive system health summary
(define-public (get-comprehensive-system-health-summary)
  (let ((total-nodes-registered (var-get total-registered-nodes))
        (total-alerts-generated (var-get total-generated-alerts)))
    (if (> total-nodes-registered u0)
      (let ((currently-active-alerts (fold count-all-unresolved-alerts 
             (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10 u11 u12 u13 u14 u15 u16 u17 u18 u19 u20 
                   u21 u22 u23 u24 u25 u26 u27 u28 u29 u30 u31 u32 u33 u34 u35 u36 u37 u38 u39 u40
                   u41 u42 u43 u44 u45 u46 u47 u48 u49 u50) u0))
            (system-health-percentage (if (> currently-active-alerts u0)
                               (if (>= (* currently-active-alerts u100) (* total-nodes-registered u20))
                                 u0
                                 (- u100 (/ (* currently-active-alerts u100) (* total-nodes-registered u5))))
                               u100)))
        (ok {
          total-registered-nodes: total-nodes-registered,
          total-generated-alerts: total-alerts-generated,
          currently-active-alerts: currently-active-alerts,
          system-health-percentage: system-health-percentage,
          overall-system-status: (if (>= system-health-percentage u80) "healthy" 
                    (if (>= system-health-percentage u50) "warning" "critical"))
        }))
      (ok {
        total-registered-nodes: u0,
        total-generated-alerts: u0,
        currently-active-alerts: u0,
        system-health-percentage: u100,
        overall-system-status: "no-nodes-registered"
      }))
  )
)

;; Private helper function to count all unresolved alerts across the system
(define-private (count-all-unresolved-alerts (alert-sequence-id uint) (current-count uint))
  (let ((alert-details (map-get? system-performance-alerts { alert-sequence-id: alert-sequence-id })))
    (match alert-details
      alert-info (if (is-eq (get alert-resolution-status alert-info) false)
              (+ current-count u1)
              current-count)
      current-count)
  )
)

;; Public function to get alert history for a specific node
(define-public (get-node-alert-history (node-identifier (string-ascii 64)))
  (begin
    (asserts! (is-some (get-network-node-details node-identifier)) ERR-NETWORK-NODE-NOT-FOUND)
    (ok (fold collect-node-specific-alerts 
         (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10 u11 u12 u13 u14 u15 u16 u17 u18 u19 u20
               u21 u22 u23 u24 u25 u26 u27 u28 u29 u30)
         { node-identifier: node-identifier, alert-history: (list) }))
  )
)

;; Private helper function to collect alerts specific to a node
(define-private (collect-node-specific-alerts 
    (alert-sequence-id uint) 
    (accumulator { node-identifier: (string-ascii 64), alert-history: (list 30 uint) }))
  (let ((alert-details (map-get? system-performance-alerts { alert-sequence-id: alert-sequence-id })))
    (match alert-details
      alert-info (if (is-eq (get affected-node-id alert-info) (get node-identifier accumulator))
              (merge accumulator { 
                alert-history: (unwrap-panic (as-max-len? 
                  (append (get alert-history accumulator) alert-sequence-id) u30))
              })
              accumulator)
      accumulator)
  )
)

;; Public function to update multiple nodes' status simultaneously
(define-public (bulk-update-multiple-nodes-status 
    (node-list (list 10 (string-ascii 64))) 
    (new-operational-status (string-ascii 16)))
  (let ((current-block-height stacks-block-height))
    (begin
      (asserts! (verify-administrator-access tx-sender) ERR-UNAUTHORIZED-ACCESS)
      (asserts! (> (len new-operational-status) u0) ERR-INVALID-METRIC-DATA)
      (ok (fold update-individual-node-status node-list 
           { operational-status: new-operational-status, 
             successfully-updated-count: u0, 
             current-block-height: current-block-height }))
    )
  )
)

;; Private helper function to update individual node status in bulk operations
(define-private (update-individual-node-status 
    (node-identifier (string-ascii 64)) 
    (accumulator { 
      operational-status: (string-ascii 16), 
      successfully-updated-count: uint, 
      current-block-height: uint 
    }))
  (let ((existing-node-info (map-get? registered-network-nodes { node-identifier: node-identifier })))
    (match existing-node-info
      node-info (begin
        (map-set registered-network-nodes
          { node-identifier: node-identifier }
          (merge node-info {
            operational-status: (get operational-status accumulator),
            last-status-update: (get current-block-height accumulator)
          })
        )
        (merge accumulator { successfully-updated-count: (+ (get successfully-updated-count accumulator) u1) }))
      accumulator)
  )
)

;; Public function to calculate average metrics over a specified time period
(define-public (calculate-node-average-metrics 
    (node-identifier (string-ascii 64)) 
    (time-range-seconds uint))
  (let ((current-block-height stacks-block-height)
        (calculation-start-time (- current-block-height time-range-seconds)))
    (begin
      (asserts! (is-some (get-network-node-details node-identifier)) ERR-NETWORK-NODE-NOT-FOUND)
      (ok (fold calculate-average-performance-metrics
           (list calculation-start-time (+ calculation-start-time u300) (+ calculation-start-time u600) 
                 (+ calculation-start-time u900) (+ calculation-start-time u1200) (+ calculation-start-time u1500) 
                 (+ calculation-start-time u1800) (+ calculation-start-time u2100) (+ calculation-start-time u2400) 
                 (+ calculation-start-time u2700))
           { 
             node-identifier: node-identifier, 
             total-latency-sum: u0, 
             total-cpu-utilization-sum: u0, 
             total-memory-utilization-sum: u0, 
             measurement-sample-count: u0,
             calculation-end-time: current-block-height
           }))
    )
  )
)

;; Private helper function to calculate average metrics across multiple time points
(define-private (calculate-average-performance-metrics 
    (measurement-timestamp uint) 
    (accumulator { 
      node-identifier: (string-ascii 64), 
      total-latency-sum: uint, 
      total-cpu-utilization-sum: uint, 
      total-memory-utilization-sum: uint, 
      measurement-sample-count: uint, 
      calculation-end-time: uint 
    }))
  (if (<= measurement-timestamp (get calculation-end-time accumulator))
    (let ((performance-metrics (map-get? node-performance-data 
          { node-identifier: (get node-identifier accumulator), measurement-timestamp: measurement-timestamp })))
      (match performance-metrics
        metrics-data (merge accumulator {
          total-latency-sum: (+ (get total-latency-sum accumulator) (get network-latency-milliseconds metrics-data)),
          total-cpu-utilization-sum: (+ (get total-cpu-utilization-sum accumulator) (get cpu-utilization-percentage metrics-data)),
          total-memory-utilization-sum: (+ (get total-memory-utilization-sum accumulator) (get memory-utilization-percentage metrics-data)),
          measurement-sample-count: (+ (get measurement-sample-count accumulator) u1)
        })
        accumulator))
    accumulator)
)