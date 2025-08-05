# StakeInsight

StakeInsight is a comprehensive real-time analytics dashboard smart contract for the OmniStake Protocol. It provides detailed insights into pool performance, user behavior, and protocol-wide statistics to enable data-driven decision making for both users and protocol administrators.

## Overview

StakeInsight tracks and analyzes key metrics across multiple dimensions:

- **Pool Performance**: TVL, APY trends, user engagement, and performance scoring
- **User Analytics**: Staking behavior, diversification scores, and activity patterns
- **Protocol Metrics**: Overall health, growth rates, and utilization statistics
- **Comparative Analysis**: Pool rankings and market share analysis
- **Historical Tracking**: Time-series data with configurable snapshot intervals

## Core Features

### Pool Analytics
- Real-time tracking of Total Value Locked (TVL), unique stakers, and average stake sizes
- Historical APY calculations with 7-day and 30-day averages
- Performance scoring based on multiple weighted factors
- Volatility analysis and trend indicators
- Market share calculations relative to total protocol TVL

### User Insights
- Individual user analytics including total pools joined and rewards earned
- Risk assessment through diversification scoring
- Activity trend analysis and engagement metrics
- First stake tracking and holding period calculations

### Protocol-Wide Metrics
- Comprehensive protocol health scoring
- Growth rate calculations across configurable timeframes
- Pool utilization rates and capacity analysis
- Reward distribution tracking and trends

### Historical Data Management
- Automated snapshot creation at configurable intervals (default: daily)
- Historical data retention with automatic cleanup capabilities
- Time-series analysis for trend identification
- Configurable data retention periods (default: 1 year)

## Smart Contract Architecture

### Data Structures

**Pool Analytics**
```clarity
pool-analytics: {
  total-value-locked: uint,
  unique-stakers: uint,
  average-stake-size: uint,
  total-rewards-paid: uint,
  apy-current: uint,
  apy-7day-avg: uint,
  apy-30day-avg: uint,
  stake-ratio: uint,
  last-updated: uint,
  performance-score: uint
}
```

**User Analytics**
```clarity
user-analytics: {
  total-pools-joined: uint,
  total-value-staked: uint,
  total-rewards-earned: uint,
  average-holding-period: uint,
  risk-score: uint,
  activity-score: uint,
  first-stake-block: uint,
  last-activity-block: uint
}
```

**Protocol Metrics**
```clarity
protocol-metrics: {
  total-tvl: uint,
  total-users: uint,
  total-pools-active: uint,
  total-rewards-distributed: uint,
  average-pool-size: uint,
  protocol-utilization: uint,
  growth-rate: int,
  health-score: uint
}
```

### Key Functions

#### Read-Only Functions

**Pool Analytics**
- `get-pool-analytics(pool-id)` - Retrieve current pool statistics
- `get-pool-performance-history(pool-id, days-back)` - Historical performance data
- `calculate-pool-apy(pool-id, timeframe-days)` - APY calculation over specified period
- `get-pool-volatility(pool-id, days)` - Volatility analysis
- `compare-pools(pool-id-1, pool-id-2)` - Side-by-side pool comparison
- `get-pool-market-share(pool-id)` - Pool's share of total protocol TVL

**User Analytics**
- `get-user-analytics(user)` - Comprehensive user statistics
- `calculate-user-diversification-score(user)` - Risk assessment scoring
- `get-user-activity-trend(user, days)` - Recent activity analysis

**Protocol Analytics**
- `get-latest-protocol-metrics()` - Current protocol-wide statistics
- `calculate-protocol-growth-rate(days)` - Growth analysis over specified period
- `get-pool-rankings(timeframe)` - Top performing pools across multiple categories
- `get-trend-indicator(metric-type, timeframe)` - Trend analysis for specific metrics

#### Public Functions

**Data Updates**
- `update-pool-analytics()` - Update pool-specific metrics
- `update-user-analytics()` - Update user behavior data
- `create-pool-snapshot()` - Generate historical snapshot
- `create-protocol-snapshot()` - Generate protocol-wide snapshot
- `update-pool-rankings()` - Refresh pool performance rankings
- `set-trend-indicator()` - Update trend analysis data

**Administrative Functions**
- `set-omnistake-contract()` - Configure OmniStake contract address
- `toggle-analytics()` - Enable/disable analytics collection
- `set-alert-threshold()` - Configure monitoring thresholds
- `cleanup-old-snapshots()` - Remove outdated historical data

## Configuration

### Constants
- `MAX_TRACKED_POOLS`: Maximum number of pools to track (default: 100)
- `SNAPSHOT_INTERVAL`: Blocks between snapshots (default: 144 blocks ≈ daily)
- `MAX_HISTORICAL_SNAPSHOTS`: Data retention period (default: 365 snapshots)
- `PRECISION`: Calculation precision factor (default: 1,000,000)

### Analytics Scoring

**Performance Score Calculation**
The performance score is a composite metric (0-10,000) based on:
- TVL contribution (25% weight)
- Current APY (25% weight)
- User engagement (25% weight)
- Reward distribution (25% weight)

**Risk Score Calculation**
User risk scores are calculated based on:
- Portfolio diversification across pools
- Stake concentration analysis
- Activity frequency patterns

**Health Score Calculation**
Protocol health scores incorporate:
- Total Value Locked trends
- User growth metrics
- Pool utilization rates

## Usage Examples

### Retrieving Pool Performance
```clarity
;; Get current analytics for pool 1
(get-pool-analytics u1)

;; Get 30-day performance history
(get-pool-performance-history u1 u30)

;; Calculate APY over last 7 days
(calculate-pool-apy u1 u7)
```

### User Analysis
```clarity
;; Get user analytics
(get-user-analytics 'SP1234...)

;; Check diversification score
(calculate-user-diversification-score 'SP1234...)

;; Get activity trend over 14 days
(get-user-activity-trend 'SP1234... u14)
```

### Protocol Monitoring
```clarity
;; Get latest protocol metrics
(get-latest-protocol-metrics)

;; Calculate 30-day growth rate
(calculate-protocol-growth-rate u30)

;; Get top performing pools
(get-pool-rankings u30)
```

## Data Management

### Snapshot System
StakeInsight automatically creates snapshots at regular intervals to maintain historical data. The snapshot system:
- Captures point-in-time metrics for all tracked pools
- Maintains protocol-wide statistics
- Enables trend analysis and growth calculations
- Automatically manages data retention

### Performance Optimization
- Efficient data structures minimize storage costs
- Configurable precision levels balance accuracy with gas costs
- Batch operations for administrative functions
- Automatic cleanup of expired historical data

## Integration

StakeInsight is designed to integrate seamlessly with the OmniStake Protocol. Integration requires:

1. Setting the OmniStake contract address using `set-omnistake-contract()`
2. Configuring analytics collection intervals based on requirements
3. Setting up automated data collection triggers
4. Implementing frontend dashboard components to visualize analytics

The contract provides a comprehensive API for building sophisticated analytics dashboards and monitoring tools for DeFi staking protocols.

## Security Features

- Owner-only administrative functions
- Parameter validation for all inputs
- Configurable analytics enable/disable functionality
- Threshold-based alerting system
- Comprehensive error handling and validation
