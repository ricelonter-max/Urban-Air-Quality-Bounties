;; Data Reward Pool Contract
;; Quality-weighted token rewards per zone
;; Incentivize accurate air quality data submissions

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-authorized (err u200))
(define-constant err-insufficient-balance (err u201))
(define-constant err-no-rewards (err u202))
(define-constant err-invalid-quality (err u203))
(define-constant err-cycle-not-ended (err u204))

;; Reward cycle duration (blocks)
(define-constant cycle-duration u1008) ;; ~1 week
(define-constant base-reward-rate u10000) ;; Base reward per submission

;; Data Variables
(define-data-var pool-balance uint u0)
(define-data-var current-cycle uint u0)
(define-data-var cycle-start-height uint u0)
(define-data-var total-rewards-distributed uint u0)

;; Data Maps

;; Pending rewards per sensor
(define-map pending-rewards
  { sensor-id: uint }
  { amount: uint, last-claim: uint }
)

;; Quality scores per sensor
(define-map quality-scores
  { sensor-id: uint }
  {
    accuracy-score: uint,
    consistency-score: uint,
    uptime-score: uint,
    total-score: uint,
    last-updated: uint
  }
)

;; Zone reward weights (higher = better incentives)
(define-map zone-weights
  { zone-id: (string-ascii 20) }
  { weight: uint, last-updated: uint }
)

;; Cycle statistics
(define-map cycle-stats
  { cycle-id: uint }
  {
    total-distributed: uint,
    sensor-count: uint,
    start-height: uint,
    end-height: uint
  }
)

;; Sensor earnings per cycle
(define-map cycle-earnings
  { sensor-id: uint, cycle-id: uint }
  { earned: uint, quality-score: uint, submissions: uint }
)

;; Distribution tracking
(define-map distribution-history
  { sensor-id: uint }
  {
    total-earned: uint,
    total-claimed: uint,
    cycles-participated: uint
  }
)

;; Private Functions

(define-private (calculate-quality-weighted-reward (base-reward uint) (quality-score uint) (zone-weight uint))
  (/ (* (* base-reward quality-score) zone-weight) u10000)
)

;; Public Functions

;; Deposit rewards into pool
(define-public (deposit-rewards (amount uint))
  (begin
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set pool-balance (+ (var-get pool-balance) amount))
    (ok true)
  )
)

;; Update zone weight
(define-public (update-zone-weight (zone-id (string-ascii 20)) (weight uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-not-authorized)
    (asserts! (<= weight u300) err-invalid-quality) ;; Max 3x multiplier
    (ok (map-set zone-weights
      { zone-id: zone-id }
      { weight: weight, last-updated: stacks-block-height }
    ))
  )
)

;; Calculate quality score for sensor
(define-public (calculate-quality-score
  (sensor-id uint)
  (accuracy uint)
  (consistency uint)
  (uptime uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-not-authorized)
    (asserts! (and (<= accuracy u100) (<= consistency u100) (<= uptime u100)) err-invalid-quality)
    (let
      (
        (total (/ (+ (+ (* accuracy u50) (* consistency u30)) (* uptime u20)) u100))
      )
      (map-set quality-scores
        { sensor-id: sensor-id }
        {
          accuracy-score: accuracy,
          consistency-score: consistency,
          uptime-score: uptime,
          total-score: total,
          last-updated: stacks-block-height
        }
      )
      (ok total)
    )
  )
)

;; Distribute rewards to sensor
(define-public (distribute-reward
  (sensor-id uint)
  (zone-id (string-ascii 20))
  (submission-count uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-not-authorized)
    (let
      (
        (quality (default-to
          { accuracy-score: u50, consistency-score: u50, uptime-score: u50, total-score: u50, last-updated: u0 }
          (map-get? quality-scores { sensor-id: sensor-id })
        ))
        (zone-weight (default-to u100 (get weight (map-get? zone-weights { zone-id: zone-id }))))
        (base-reward (* base-reward-rate submission-count))
        (final-reward (calculate-quality-weighted-reward base-reward (get total-score quality) zone-weight))
      )
      (asserts! (>= (var-get pool-balance) final-reward) err-insufficient-balance)
      ;; Update pending rewards
      (let
        (
          (current-pending (default-to { amount: u0, last-claim: u0 } (map-get? pending-rewards { sensor-id: sensor-id })))
        )
        (map-set pending-rewards
          { sensor-id: sensor-id }
          { amount: (+ (get amount current-pending) final-reward), last-claim: (get last-claim current-pending) }
        )
      )
      ;; Update cycle earnings
      (map-set cycle-earnings
        { sensor-id: sensor-id, cycle-id: (var-get current-cycle) }
        {
          earned: final-reward,
          quality-score: (get total-score quality),
          submissions: submission-count
        }
      )
      ;; Update distribution history
      (let
        (
          (history (default-to
            { total-earned: u0, total-claimed: u0, cycles-participated: u0 }
            (map-get? distribution-history { sensor-id: sensor-id })
          ))
        )
        (map-set distribution-history
          { sensor-id: sensor-id }
          {
            total-earned: (+ (get total-earned history) final-reward),
            total-claimed: (get total-claimed history),
            cycles-participated: (+ (get cycles-participated history) u1)
          }
        )
      )
      (ok final-reward)
    )
  )
)

;; Sensor operator claims rewards
(define-public (claim-rewards (sensor-id uint))
  (let
    (
      (pending (unwrap! (map-get? pending-rewards { sensor-id: sensor-id }) err-no-rewards))
      (amount (get amount pending))
    )
    (asserts! (> amount u0) err-no-rewards)
    (asserts! (>= (var-get pool-balance) amount) err-insufficient-balance)
    ;; Transfer rewards
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
    ;; Update pending rewards
    (map-set pending-rewards
      { sensor-id: sensor-id }
      { amount: u0, last-claim: stacks-block-height }
    )
    ;; Update distribution history
    (let
      (
        (history (unwrap! (map-get? distribution-history { sensor-id: sensor-id }) err-no-rewards))
      )
      (map-set distribution-history
        { sensor-id: sensor-id }
        (merge history { total-claimed: (+ (get total-claimed history) amount) })
      )
    )
    (var-set pool-balance (- (var-get pool-balance) amount))
    (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) amount))
    (ok amount)
  )
)

;; Start new reward cycle
(define-public (start-new-cycle)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-not-authorized)
    (asserts! (>= stacks-block-height (+ (var-get cycle-start-height) cycle-duration)) err-cycle-not-ended)
    ;; Record previous cycle stats
    (map-set cycle-stats
      { cycle-id: (var-get current-cycle) }
      {
        total-distributed: u0,
        sensor-count: u0,
        start-height: (var-get cycle-start-height),
        end-height: stacks-block-height
      }
    )
    ;; Start new cycle
    (var-set current-cycle (+ (var-get current-cycle) u1))
    (var-set cycle-start-height stacks-block-height)
    (ok (var-get current-cycle))
  )
)

;; Emergency withdraw (admin only)
(define-public (emergency-withdraw (amount uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-not-authorized)
    (asserts! (>= (var-get pool-balance) amount) err-insufficient-balance)
    (try! (as-contract (stx-transfer? amount tx-sender recipient)))
    (var-set pool-balance (- (var-get pool-balance) amount))
    (ok true)
  )
)

;; Read-Only Functions

;; Get pool balance
(define-read-only (get-pool-balance)
  (ok (var-get pool-balance))
)

;; Get pending rewards
(define-read-only (get-pending-rewards (sensor-id uint))
  (ok (map-get? pending-rewards { sensor-id: sensor-id }))
)

;; Get quality metrics
(define-read-only (get-quality-metrics (sensor-id uint))
  (ok (map-get? quality-scores { sensor-id: sensor-id }))
)

;; Get zone weight
(define-read-only (get-zone-weight (zone-id (string-ascii 20)))
  (ok (map-get? zone-weights { zone-id: zone-id }))
)

;; Get cycle info
(define-read-only (get-cycle-info)
  (ok {
    current-cycle: (var-get current-cycle),
    cycle-start: (var-get cycle-start-height),
    cycle-end: (+ (var-get cycle-start-height) cycle-duration),
    blocks-remaining: (if (> (+ (var-get cycle-start-height) cycle-duration) stacks-block-height)
      (- (+ (var-get cycle-start-height) cycle-duration) stacks-block-height)
      u0
    )
  })
)

;; Get cycle stats
(define-read-only (get-cycle-stats (cycle-id uint))
  (ok (map-get? cycle-stats { cycle-id: cycle-id }))
)

;; Get cycle earnings
(define-read-only (get-cycle-earnings (sensor-id uint) (cycle-id uint))
  (ok (map-get? cycle-earnings { sensor-id: sensor-id, cycle-id: cycle-id }))
)

;; Get distribution history
(define-read-only (get-distribution-history (sensor-id uint))
  (ok (map-get? distribution-history { sensor-id: sensor-id }))
)

;; Get total distributed
(define-read-only (get-total-distributed)
  (ok (var-get total-rewards-distributed))
)

;; title: data-reward-pool
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

