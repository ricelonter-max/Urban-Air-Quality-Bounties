;; Sensor Oracle Bridge Contract
;; Signed PM2.5/NO2 submissions with stake-slashing for outliers
;; Community air quality monitoring with data validation

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-authorized (err u100))
(define-constant err-sensor-not-found (err u101))
(define-constant err-insufficient-stake (err u102))
(define-constant err-already-registered (err u103))
(define-constant err-invalid-reading (err u104))
(define-constant err-sensor-slashed (err u105))

;; Stake requirements
(define-constant minimum-stake u1000000) ;; 1 STX in micro-STX
(define-constant slash-penalty u100000) ;; 0.1 STX penalty

;; Outlier thresholds (percentage deviation)
(define-constant outlier-threshold-pm25 u50) ;; 50% deviation
(define-constant outlier-threshold-no2 u50)

;; Data Variables
(define-data-var sensor-counter uint u0)
(define-data-var reading-counter uint u0)
(define-data-var total-stake uint u0)

;; Data Maps

;; Sensor registration
(define-map sensors
  { sensor-id: uint }
  {
    operator: principal,
    zone-id: (string-ascii 20),
    stake-amount: uint,
    registered-at: uint,
    total-submissions: uint,
    outlier-count: uint,
    is-active: bool,
    reputation-score: uint
  }
)

;; Sensor readings
(define-map readings
  { reading-id: uint }
  {
    sensor-id: uint,
    pm25: uint,
    no2: uint,
    timestamp: uint,
    block-height: uint,
    is-validated: bool
  }
)

;; Zone averages (for outlier detection)
(define-map zone-averages
  { zone-id: (string-ascii 20) }
  {
    avg-pm25: uint,
    avg-no2: uint,
    sensor-count: uint,
    last-updated: uint
  }
)

;; Validator authorization
(define-map authorized-validators
  { validator: principal }
  { authorized: bool, authorized-at: uint }
)

;; Sensor operator lookup
(define-map operator-sensors
  { operator: principal, index: uint }
  { sensor-id: uint }
)

(define-map operator-sensor-count
  { operator: principal }
  { count: uint }
)

;; Private Functions

(define-private (is-validator (account principal))
  (default-to false (get authorized (map-get? authorized-validators { validator: account })))
)

(define-private (calculate-deviation (value uint) (average uint))
  (if (> value average)
    (/ (* (- value average) u100) average)
    (/ (* (- average value) u100) average)
  )
)

(define-private (is-outlier-pm25 (value uint) (zone-avg uint))
  (if (is-eq zone-avg u0)
    false
    (> (calculate-deviation value zone-avg) outlier-threshold-pm25)
  )
)

(define-private (is-outlier-no2 (value uint) (zone-avg uint))
  (if (is-eq zone-avg u0)
    false
    (> (calculate-deviation value zone-avg) outlier-threshold-no2)
  )
)

;; Public Functions

;; Authorize validator
(define-public (authorize-validator (validator principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-not-authorized)
    (ok (map-set authorized-validators
      { validator: validator }
      { authorized: true, authorized-at: stacks-block-height }
    ))
  )
)

;; Register new sensor with stake
(define-public (register-sensor (zone-id (string-ascii 20)) (stake-amount uint))
  (let
    (
      (sensor-id (var-get sensor-counter))
      (operator-index (default-to u0 (get count (map-get? operator-sensor-count { operator: tx-sender }))))
    )
    (asserts! (>= stake-amount minimum-stake) err-insufficient-stake)
    ;; Transfer stake to contract
    (try! (stx-transfer? stake-amount tx-sender (as-contract tx-sender)))
    ;; Register sensor
    (map-set sensors
      { sensor-id: sensor-id }
      {
        operator: tx-sender,
        zone-id: zone-id,
        stake-amount: stake-amount,
        registered-at: stacks-block-height,
        total-submissions: u0,
        outlier-count: u0,
        is-active: true,
        reputation-score: u100
      }
    )
    ;; Track operator's sensors
    (map-set operator-sensors
      { operator: tx-sender, index: operator-index }
      { sensor-id: sensor-id }
    )
    (map-set operator-sensor-count
      { operator: tx-sender }
      { count: (+ operator-index u1) }
    )
    (var-set sensor-counter (+ sensor-id u1))
    (var-set total-stake (+ (var-get total-stake) stake-amount))
    (ok sensor-id)
  )
)

;; Submit sensor reading
(define-public (submit-reading (sensor-id uint) (pm25 uint) (no2 uint) (timestamp uint))
  (let
    (
      (reading-id (var-get reading-counter))
      (sensor (unwrap! (map-get? sensors { sensor-id: sensor-id }) err-sensor-not-found))
    )
    (asserts! (is-eq (get operator sensor) tx-sender) err-not-authorized)
    (asserts! (get is-active sensor) err-sensor-slashed)
    ;; Store reading
    (map-set readings
      { reading-id: reading-id }
      {
        sensor-id: sensor-id,
        pm25: pm25,
        no2: no2,
        timestamp: timestamp,
        block-height: stacks-block-height,
        is-validated: false
      }
    )
    ;; Update sensor stats
    (map-set sensors
      { sensor-id: sensor-id }
      (merge sensor { total-submissions: (+ (get total-submissions sensor) u1) })
    )
    ;; Update zone averages
    (let
      (
        (zone-avg (default-to
          { avg-pm25: pm25, avg-no2: no2, sensor-count: u1, last-updated: stacks-block-height }
          (map-get? zone-averages { zone-id: (get zone-id sensor) })
        ))
      )
      (map-set zone-averages
        { zone-id: (get zone-id sensor) }
        {
          avg-pm25: (/ (+ (* (get avg-pm25 zone-avg) (get sensor-count zone-avg)) pm25) (+ (get sensor-count zone-avg) u1)),
          avg-no2: (/ (+ (* (get avg-no2 zone-avg) (get sensor-count zone-avg)) no2) (+ (get sensor-count zone-avg) u1)),
          sensor-count: (get sensor-count zone-avg),
          last-updated: stacks-block-height
        }
      )
    )
    (var-set reading-counter (+ reading-id u1))
    (ok reading-id)
  )
)

;; Slash sensor for outlier data
(define-public (slash-sensor (sensor-id uint) (reason (string-ascii 100)))
  (let
    (
      (sensor (unwrap! (map-get? sensors { sensor-id: sensor-id }) err-sensor-not-found))
    )
    (asserts! (is-validator tx-sender) err-not-authorized)
    (asserts! (get is-active sensor) err-sensor-slashed)
    ;; Apply penalty
    (let
      (
        (new-stake (if (> (get stake-amount sensor) slash-penalty)
          (- (get stake-amount sensor) slash-penalty)
          u0
        ))
        (new-reputation (if (> (get reputation-score sensor) u10)
          (- (get reputation-score sensor) u10)
          u0
        ))
      )
      ;; Update sensor
      (map-set sensors
        { sensor-id: sensor-id }
        (merge sensor
          {
            stake-amount: new-stake,
            outlier-count: (+ (get outlier-count sensor) u1),
            reputation-score: new-reputation,
            is-active: (> new-stake u0)
          }
        )
      )
      (var-set total-stake (- (var-get total-stake) slash-penalty))
      (ok true)
    )
  )
)

;; Deregister sensor and recover stake
(define-public (deregister-sensor (sensor-id uint))
  (let
    (
      (sensor (unwrap! (map-get? sensors { sensor-id: sensor-id }) err-sensor-not-found))
    )
    (asserts! (is-eq (get operator sensor) tx-sender) err-not-authorized)
    ;; Return stake
    (try! (as-contract (stx-transfer? (get stake-amount sensor) tx-sender (get operator sensor))))
    ;; Deactivate sensor
    (map-set sensors
      { sensor-id: sensor-id }
      (merge sensor { is-active: false, stake-amount: u0 })
    )
    (var-set total-stake (- (var-get total-stake) (get stake-amount sensor)))
    (ok true)
  )
)

;; Update sensor zone
(define-public (update-sensor-location (sensor-id uint) (new-zone-id (string-ascii 20)))
  (let
    (
      (sensor (unwrap! (map-get? sensors { sensor-id: sensor-id }) err-sensor-not-found))
    )
    (asserts! (is-eq (get operator sensor) tx-sender) err-not-authorized)
    (ok (map-set sensors
      { sensor-id: sensor-id }
      (merge sensor { zone-id: new-zone-id })
    ))
  )
)

;; Read-Only Functions

;; Get sensor details
(define-read-only (get-sensor-details (sensor-id uint))
  (ok (map-get? sensors { sensor-id: sensor-id }))
)

;; Get reading
(define-read-only (get-reading (reading-id uint))
  (ok (map-get? readings { reading-id: reading-id }))
)

;; Get zone average
(define-read-only (get-zone-average (zone-id (string-ascii 20)))
  (ok (map-get? zone-averages { zone-id: zone-id }))
)

;; Check if reading is outlier
(define-read-only (is-outlier (reading-id uint))
  (match (map-get? readings { reading-id: reading-id })
    reading
      (match (map-get? sensors { sensor-id: (get sensor-id reading) })
        sensor
          (match (map-get? zone-averages { zone-id: (get zone-id sensor) })
            zone-avg
              (ok (or
                (is-outlier-pm25 (get pm25 reading) (get avg-pm25 zone-avg))
                (is-outlier-no2 (get no2 reading) (get avg-no2 zone-avg))
              ))
            (ok false)
          )
        err-sensor-not-found
      )
    err-invalid-reading
  )
)

;; Get sensor reputation
(define-read-only (get-sensor-reputation (sensor-id uint))
  (match (map-get? sensors { sensor-id: sensor-id })
    sensor (ok (get reputation-score sensor))
    err-sensor-not-found
  )
)

;; Get stake amount
(define-read-only (get-stake-amount (sensor-id uint))
  (match (map-get? sensors { sensor-id: sensor-id })
    sensor (ok (get stake-amount sensor))
    err-sensor-not-found
  )
)

;; Get total sensors
(define-read-only (get-total-sensors)
  (ok (var-get sensor-counter))
)

;; Get total readings
(define-read-only (get-total-readings)
  (ok (var-get reading-counter))
)

;; Get operator sensor
(define-read-only (get-operator-sensor (operator principal) (index uint))
  (ok (map-get? operator-sensors { operator: operator, index: index }))
)

;; title: sensor-oracle-bridge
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

