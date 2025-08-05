;; StakeInsight - Real-time Analytics Dashboard for OmniStake Protocol
;; Provides comprehensive analytics for pool performance, user metrics, and protocol statistics

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant MAX_TRACKED_POOLS u100)
(define-constant SNAPSHOT_INTERVAL u144) ;; Daily snapshots (144 blocks)
(define-constant MAX_HISTORICAL_SNAPSHOTS u365) ;; Keep 1 year of data
(define-constant PRECISION u1000000) ;; 6 decimal precision

;; Error codes
(define-constant ERR_NOT_AUTHORIZED (err u200))
(define-constant ERR_INVALID_POOL (err u201))
(define-constant ERR_INVALID_TIMEFRAME (err u202))
(define-constant ERR_NO_DATA_AVAILABLE (err u203))
(define-constant ERR_CALCULATION_ERROR (err u204))
(define-constant ERR_SNAPSHOT_TOO_RECENT (err u205))
(define-constant ERR_INVALID_PARAMETERS (err u206))

;; Data Variables
(define-data-var analytics-active bool true)
(define-data-var last-global-snapshot-block uint u0)
(define-data-var total-tracked-pools uint u0)
(define-data-var omnistake-contract principal tx-sender) ;; Will be set to actual OmniStake contract

;; Pool Performance Tracking
(define-map pool-analytics
  uint ;; pool-id
  {
    total-value-locked: uint,
    unique-stakers: uint,
    average-stake-size: uint,
    total-rewards-paid: uint,
    apy-current: uint, ;; Current APY in basis points
    apy-7day-avg: uint, ;; 7-day average APY
    apy-30day-avg: uint, ;; 30-day average APY
    stake-ratio: uint, ;; Percentage of total protocol TVL
    last-updated: uint,
    performance-score: uint ;; 0-10000 (0-100%) performance ranking
  }
)

;; Historical Snapshots for Time-Series Analysis
(define-map pool-snapshots
  { pool-id: uint, snapshot-block: uint }
  {
    tvl-snapshot: uint,
    stakers-snapshot: uint,
    avg-stake-snapshot: uint,
    apy-snapshot: uint,
    rewards-distributed: uint,
    timestamp: uint
  }
)

;; User Analytics Aggregation
(define-map user-analytics
  principal
  {
    total-pools-joined: uint,
    total-value-staked: uint,
    total-rewards-earned: uint,
    average-holding-period: uint, ;; in blocks
    risk-score: uint, ;; 0-10000 based on diversification
    activity-score: uint, ;; 0-10000 based on frequency of actions
    first-stake-block: uint,
    last-activity-block: uint
  }
)

;; Protocol-Level Analytics
(define-map protocol-metrics
  uint ;; snapshot-block
  {
    total-tvl: uint,
    total-users: uint,
    total-pools-active: uint,
    total-rewards-distributed: uint,
    average-pool-size: uint,
    protocol-utilization: uint, ;; Percentage of available pools being used
    growth-rate: int, ;; Period-over-period growth rate
    health-score: uint ;; Overall protocol health (0-10000)
  }
)

;; Pool Comparison Rankings
(define-map pool-rankings
  uint ;; ranking-period (in blocks)
  {
    top-performers: (list 10 uint), ;; Top 10 pool IDs by performance
    highest-tvl: (list 10 uint), ;; Top 10 by TVL
    most-active: (list 10 uint), ;; Top 10 by user activity
    best-apy: (list 10 uint), ;; Top 10 by APY
    last-updated: uint
  }
)

;; Trend Analysis Data
(define-map trend-indicators
  { metric-type: (string-ascii 32), timeframe: uint }
  {
    current-value: uint,
    trend-direction: int, ;; -1 (down), 0 (flat), 1 (up)
    volatility-score: uint, ;; 0-10000
    confidence-level: uint, ;; 0-10000
    prediction-next-period: uint
  }
)

;; Alert Thresholds and Monitoring
(define-map alert-thresholds
  (string-ascii 32) ;; alert-type
  {
    threshold-value: uint,
    is-active: bool,
    last-triggered: uint,
    trigger-count: uint
  }
)

;; Read-only Functions - Pool Analytics

(define-read-only (get-pool-analytics (pool-id uint))
  (map-get? pool-analytics pool-id)
)

(define-read-only (get-pool-performance-history (pool-id uint) (days-back uint))
  (let (
    (blocks-back (* days-back SNAPSHOT_INTERVAL))
    (start-block (if (> stacks-block-height blocks-back) 
                    (- stacks-block-height blocks-back) 
                    u0))
  )
    (get-pool-snapshots-range pool-id start-block stacks-block-height)
  )
)

(define-read-only (get-pool-snapshots-range (pool-id uint) (start-block uint) (end-block uint))
  (let (
    (snapshot-key { pool-id: pool-id, snapshot-block: start-block })
    (end-key { pool-id: pool-id, snapshot-block: end-block })
  )
    {
      start-snapshot: (map-get? pool-snapshots snapshot-key),
      end-snapshot: (map-get? pool-snapshots end-key)
    }
  )
)

(define-read-only (get-single-snapshot (snapshot-key { pool-id: uint, snapshot-block: uint }))
  (map-get? pool-snapshots snapshot-key)
)

(define-read-only (calculate-pool-apy (pool-id uint) (timeframe-days uint))
  (let (
    (current-analytics (get-pool-analytics pool-id))
    (days-back-blocks (* timeframe-days SNAPSHOT_INTERVAL))
    (historical-block (if (> stacks-block-height days-back-blocks)
                        (- stacks-block-height days-back-blocks)
                        u0))
    (historical-snapshot (map-get? pool-snapshots { pool-id: pool-id, snapshot-block: historical-block }))
  )
    (match current-analytics
      current-data
      (match historical-snapshot
        historical-data
        (calculate-apy-from-snapshots current-data historical-data timeframe-days)
        u0
      )
      u0
    )
  )
)

(define-read-only (get-pool-volatility (pool-id uint) (days uint))
  (let (
    (current-snapshot (map-get? pool-snapshots { pool-id: pool-id, snapshot-block: stacks-block-height }))
    (past-block (if (> stacks-block-height (* days SNAPSHOT_INTERVAL))
                   (- stacks-block-height (* days SNAPSHOT_INTERVAL))
                   u0))
    (past-snapshot (map-get? pool-snapshots { pool-id: pool-id, snapshot-block: past-block }))
  )
    (match current-snapshot
      current-data
      (match past-snapshot
        past-data
        (let (
          (current-apy (get apy-snapshot current-data))
          (past-apy (get apy-snapshot past-data))
          (apy-diff (if (> current-apy past-apy)
                      (- current-apy past-apy)
                      (- past-apy current-apy)))
        )
          (if (> past-apy u0)
            (/ (* apy-diff u10000) past-apy)
            u0
          )
        )
        u0
      )
      u0
    )
  )
)

;; Read-only Functions - User Analytics

(define-read-only (get-user-analytics (user principal))
  (map-get? user-analytics user)
)

(define-read-only (calculate-user-diversification-score (user principal))
  (let (
    (user-data (get-user-analytics user))
  )
    (match user-data
      analytics-data
      (let (
        (pools-joined (get total-pools-joined analytics-data))
        (total-staked (get total-value-staked analytics-data))
        (base-score (* pools-joined u1000))
      )
        (if (> pools-joined u0)
          (if (> base-score u10000) u10000 base-score) ;; Cap at 10000
          u0
        )
      )
      u0
    )
  )
)

(define-read-only (get-user-activity-trend (user principal) (days uint))
  (let (
    (user-data (get-user-analytics user))
    (blocks-in-period (* days SNAPSHOT_INTERVAL))
  )
    (match user-data
      analytics-data
      (let (
        (last-activity (get last-activity-block analytics-data))
        (blocks-since-activity (- stacks-block-height last-activity))
      )
        {
          active-recently: (< blocks-since-activity blocks-in-period),
          activity-score: (get activity-score analytics-data),
          days-since-last-activity: (/ blocks-since-activity SNAPSHOT_INTERVAL)
        }
      )
      { active-recently: false, activity-score: u0, days-since-last-activity: u365 }
    )
  )
)

;; Read-only Functions - Protocol Analytics

(define-read-only (get-protocol-metrics (snapshot-block uint))
  (map-get? protocol-metrics snapshot-block)
)

(define-read-only (get-latest-protocol-metrics)
  (get-protocol-metrics (var-get last-global-snapshot-block))
)

(define-read-only (calculate-protocol-growth-rate (days uint))
  (let (
    (current-block stacks-block-height)
    (past-block (if (> current-block (* days SNAPSHOT_INTERVAL))
                   (- current-block (* days SNAPSHOT_INTERVAL))
                   u0))
    (current-metrics (get-latest-protocol-metrics))
    (past-metrics (get-protocol-metrics past-block))
  )
    (match current-metrics
      current-data
      (match past-metrics
        past-data
        (calculate-growth-rate current-data past-data)
        0
      )
      0
    )
  )
)

(define-read-only (get-pool-rankings (timeframe uint))
  (default-to 
    { 
      top-performers: (list),
      highest-tvl: (list),
      most-active: (list),
      best-apy: (list),
      last-updated: u0
    }
    (map-get? pool-rankings timeframe)
  )
)

(define-read-only (get-trend-indicator (metric-type (string-ascii 32)) (timeframe uint))
  (map-get? trend-indicators { metric-type: metric-type, timeframe: timeframe })
)

;; Read-only Functions - Comparative Analytics

(define-read-only (compare-pools (pool-id-1 uint) (pool-id-2 uint))
  (let (
    (pool1-analytics (get-pool-analytics pool-id-1))
    (pool2-analytics (get-pool-analytics pool-id-2))
  )
    (match pool1-analytics
      analytics1
      (match pool2-analytics
        analytics2
        {
          tvl-comparison: (if (> (get total-value-locked analytics1) (get total-value-locked analytics2)) 1 -1),
          apy-comparison: (if (> (get apy-current analytics1) (get apy-current analytics2)) 1 -1),
          users-comparison: (if (> (get unique-stakers analytics1) (get unique-stakers analytics2)) 1 -1),
          performance-comparison: (if (> (get performance-score analytics1) (get performance-score analytics2)) 1 -1)
        }
        { tvl-comparison: 0, apy-comparison: 0, users-comparison: 0, performance-comparison: 0 }
      )
      { tvl-comparison: 0, apy-comparison: 0, users-comparison: 0, performance-comparison: 0 }
    )
  )
)

(define-read-only (get-pool-market-share (pool-id uint))
  (let (
    (pool-analytics-data (get-pool-analytics pool-id))
    (protocol-metrics-data (get-latest-protocol-metrics))
  )
    (match pool-analytics-data
      pool-data
      (match protocol-metrics-data
        protocol-data
        (let (
          (pool-tvl (get total-value-locked pool-data))
          (total-tvl (get total-tvl protocol-data))
        )
          (if (> total-tvl u0)
            (/ (* pool-tvl u10000) total-tvl) ;; Return as basis points
            u0
          )
        )
        u0
      )
      u0
    )
  )
)

;; Private Helper Functions

(define-private (min-uint (a uint) (b uint))
  (if (< a b) a b)
)

(define-private (max-uint (a uint) (b uint))
  (if (> a b) a b)
)

(define-private (extract-apy-from-snapshot (snapshot (optional { tvl-snapshot: uint, stakers-snapshot: uint, avg-stake-snapshot: uint, apy-snapshot: uint, rewards-distributed: uint, timestamp: uint })))
  (match snapshot
    snapshot-data (get apy-snapshot snapshot-data)
    u0
  )
)

(define-private (calculate-volatility-simple (current-val uint) (past-val uint))
  ;; Simplified volatility calculation between two values
  (if (and (> current-val u0) (> past-val u0))
    (let (
      (diff (if (> current-val past-val)
               (- current-val past-val)
               (- past-val current-val)))
    )
      (/ (* diff u10000) past-val) ;; Return as basis points
    )
    u0
  )
)

(define-private (calculate-apy-from-snapshots (current { total-value-locked: uint, unique-stakers: uint, average-stake-size: uint, total-rewards-paid: uint, apy-current: uint, apy-7day-avg: uint, apy-30day-avg: uint, stake-ratio: uint, last-updated: uint, performance-score: uint }) (historical { tvl-snapshot: uint, stakers-snapshot: uint, avg-stake-snapshot: uint, apy-snapshot: uint, rewards-distributed: uint, timestamp: uint }) (days uint))
  (let (
    (current-rewards (get total-rewards-paid current))
    (historical-rewards (get rewards-distributed historical))
    (rewards-growth (- current-rewards historical-rewards))
    (historical-tvl (get tvl-snapshot historical))
  )
    (if (and (> historical-tvl u0) (> days u0))
      ;; Annualized return calculation
      (/ (* (* rewards-growth u36500) u100) (* historical-tvl days))
      u0
    )
  )
)

(define-private (calculate-growth-rate (current { total-tvl: uint, total-users: uint, total-pools-active: uint, total-rewards-distributed: uint, average-pool-size: uint, protocol-utilization: uint, growth-rate: int, health-score: uint }) (past { total-tvl: uint, total-users: uint, total-pools-active: uint, total-rewards-distributed: uint, average-pool-size: uint, protocol-utilization: uint, growth-rate: int, health-score: uint }))
  (let (
    (current-tvl (get total-tvl current))
    (past-tvl (get total-tvl past))
  )
    (if (> past-tvl u0)
      (to-int (/ (* (- current-tvl past-tvl) u10000) past-tvl))
      0
    )
  )
)

(define-private (calculate-performance-score (tvl uint) (apy uint) (users uint) (rewards uint))
  ;; Composite performance score based on multiple factors
  (let (
    (tvl-score (let ((score (/ tvl u1000))) (if (> score u2500) u2500 score))) ;; Max 25% weight
    (apy-score (let ((score (/ apy u4))) (if (> score u2500) u2500 score))) ;; Max 25% weight (APY in basis points)
    (user-score (let ((score (* users u100))) (if (> score u2500) u2500 score))) ;; Max 25% weight
    (reward-score (let ((score (/ rewards u1000))) (if (> score u2500) u2500 score))) ;; Max 25% weight
  )
    (+ tvl-score apy-score user-score reward-score)
  )
)

;; Public Functions - Data Collection

(define-public (update-pool-analytics (pool-id uint) (tvl uint) (unique-stakers uint) (avg-stake uint) (total-rewards uint) (current-apy uint))
  (begin
    (asserts! (var-get analytics-active) ERR_NOT_AUTHORIZED)
    (asserts! (> tvl u0) ERR_INVALID_PARAMETERS)
    
    (let (
      (performance-score (calculate-performance-score tvl current-apy unique-stakers total-rewards))
      (existing-analytics (get-pool-analytics pool-id))
    )
      (map-set pool-analytics pool-id {
        total-value-locked: tvl,
        unique-stakers: unique-stakers,
        average-stake-size: avg-stake,
        total-rewards-paid: total-rewards,
        apy-current: current-apy,
        apy-7day-avg: (match existing-analytics
                        existing-data (/ (+ (get apy-7day-avg existing-data) current-apy) u2)
                        current-apy),
        apy-30day-avg: (match existing-analytics
                         existing-data (/ (+ (get apy-30day-avg existing-data) current-apy) u2)
                         current-apy),
        stake-ratio: u0, ;; Will be calculated in batch update
        last-updated: stacks-block-height,
        performance-score: performance-score
      })
      (ok true)
    )
  )
)

(define-public (create-pool-snapshot (pool-id uint))
  (let (
    (current-analytics (unwrap! (get-pool-analytics pool-id) ERR_INVALID_POOL))
    (last-snapshot-block (var-get last-global-snapshot-block))
  )
    (asserts! (>= (- stacks-block-height last-snapshot-block) SNAPSHOT_INTERVAL) ERR_SNAPSHOT_TOO_RECENT)
    
    (map-set pool-snapshots { pool-id: pool-id, snapshot-block: stacks-block-height } {
      tvl-snapshot: (get total-value-locked current-analytics),
      stakers-snapshot: (get unique-stakers current-analytics),
      avg-stake-snapshot: (get average-stake-size current-analytics),
      apy-snapshot: (get apy-current current-analytics),
      rewards-distributed: (get total-rewards-paid current-analytics),
      timestamp: stacks-block-height
    })
    (ok true)
  )
)

(define-public (update-user-analytics (user principal) (pools-joined uint) (value-staked uint) (rewards-earned uint) (avg-holding uint))
  (begin
    (asserts! (var-get analytics-active) ERR_NOT_AUTHORIZED)
    
    (let (
      (risk-score (calculate-user-diversification-score user))
      (existing-data (get-user-analytics user))
      (first-stake (match existing-data
                     existing (get first-stake-block existing)
                     stacks-block-height))
    )
      (map-set user-analytics user {
        total-pools-joined: pools-joined,
        total-value-staked: value-staked,
        total-rewards-earned: rewards-earned,
        average-holding-period: avg-holding,
        risk-score: risk-score,
        activity-score: (let ((score (* pools-joined u500))) (if (> score u10000) u10000 score)), ;; Simple activity score
        first-stake-block: first-stake,
        last-activity-block: stacks-block-height
      })
      (ok true)
    )
  )
)

(define-public (create-protocol-snapshot (total-tvl uint) (total-users uint) (active-pools uint) (total-rewards uint))
  (let (
    (avg-pool-size (if (> active-pools u0) (/ total-tvl active-pools) u0))
    (utilization (if (> MAX_TRACKED_POOLS u0) (/ (* active-pools u10000) MAX_TRACKED_POOLS) u0))
    (growth-rate (calculate-protocol-growth-rate u7)) ;; 7-day growth
    (health-score (calculate-protocol-health-score total-tvl total-users active-pools))
  )
    (map-set protocol-metrics stacks-block-height {
      total-tvl: total-tvl,
      total-users: total-users,
      total-pools-active: active-pools,
      total-rewards-distributed: total-rewards,
      average-pool-size: avg-pool-size,
      protocol-utilization: utilization,
      growth-rate: growth-rate,
      health-score: health-score
    })
    
    (var-set last-global-snapshot-block stacks-block-height)
    (ok true)
  )
)

(define-public (update-pool-rankings)
  (begin
    (asserts! (var-get analytics-active) ERR_NOT_AUTHORIZED)
    
    ;; Simplified ranking update - in practice would be more sophisticated
    (map-set pool-rankings stacks-block-height {
      top-performers: (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10),
      highest-tvl: (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10),
      most-active: (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10),
      best-apy: (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10),
      last-updated: stacks-block-height
    })
    (ok true)
  )
)

(define-public (set-trend-indicator (metric-type (string-ascii 32)) (timeframe uint) (current-value uint) (trend-direction int) (volatility uint) (confidence uint) (prediction uint))
  (begin
    (asserts! (var-get analytics-active) ERR_NOT_AUTHORIZED)
    (asserts! (and (>= trend-direction -1) (<= trend-direction 1)) ERR_INVALID_PARAMETERS)
    (asserts! (<= volatility u10000) ERR_INVALID_PARAMETERS)
    (asserts! (<= confidence u10000) ERR_INVALID_PARAMETERS)
    
    (map-set trend-indicators { metric-type: metric-type, timeframe: timeframe } {
      current-value: current-value,
      trend-direction: trend-direction,
      volatility-score: volatility,
      confidence-level: confidence,
      prediction-next-period: prediction
    })
    (ok true)
  )
)

;; Private helper for protocol health score calculation
(define-private (calculate-protocol-health-score (tvl uint) (users uint) (pools uint))
  (let (
    (tvl-health (let ((score (/ tvl u10000))) (if (> score u3333) u3333 score))) ;; Max 33.33% weight
    (user-health (let ((score (* users u10))) (if (> score u3333) u3333 score))) ;; Max 33.33% weight  
    (pool-health (let ((score (* pools u100))) (if (> score u3334) u3334 score))) ;; Max 33.34% weight
  )
    (+ tvl-health user-health pool-health)
  )
)

;; Admin Functions

(define-public (set-omnistake-contract (contract-address principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (var-set omnistake-contract contract-address)
    (ok true)
  )
)

(define-public (toggle-analytics)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (var-set analytics-active (not (var-get analytics-active)))
    (ok (var-get analytics-active))
  )
)

(define-public (set-alert-threshold (alert-type (string-ascii 32)) (threshold uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (asserts! (> threshold u0) ERR_INVALID_PARAMETERS)
    
    (map-set alert-thresholds alert-type {
      threshold-value: threshold,
      is-active: true,
      last-triggered: u0,
      trigger-count: u0
    })
    (ok true)
  )
)

(define-public (cleanup-old-snapshots (pool-id uint) (cutoff-block uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (asserts! (< cutoff-block stacks-block-height) ERR_INVALID_PARAMETERS)
    
    ;; In practice, would implement batch deletion logic
    ;; For now, just return success
    (ok true)
  )
)