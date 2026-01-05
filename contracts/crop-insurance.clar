;; Agricultural Crop Insurance Smart Contract
;; Automated insurance system that triggers payouts based on satellite weather data

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-policy-not-found (err u102))
(define-constant err-policy-expired (err u103))
(define-constant err-policy-inactive (err u104))
(define-constant err-insufficient-payment (err u105))
(define-constant err-invalid-parameters (err u106))
(define-constant err-already-claimed (err u107))
(define-constant err-oracle-not-authorized (err u108))
(define-constant err-contract-paused (err u109))
(define-constant err-invalid-coordinates (err u110))
(define-constant err-invalid-weather-type (err u111))
(define-constant err-no-payout-due (err u112))

;; Weather event types
(define-constant weather-type-drought u1)
(define-constant weather-type-flood u2)
(define-constant weather-type-temperature u3)
(define-constant weather-type-storm u4)

;; Crop types
(define-constant crop-wheat u1)
(define-constant crop-corn u2)
(define-constant crop-rice u3)
(define-constant crop-soybeans u4)
(define-constant crop-vegetables u5)

;; Data Variables
(define-data-var contract-paused bool false)
(define-data-var policy-counter uint u0)
(define-data-var weather-event-counter uint u0)
(define-data-var total-premiums-collected uint u0)
(define-data-var total-payouts-distributed uint u0)
(define-data-var min-coverage-amount uint u1000000)
(define-data-var max-coverage-amount uint u100000000)
(define-data-var base-premium-rate uint u5)

;; Data Maps
(define-map authorized-oracles principal bool)

(define-map policies
  { policy-id: uint }
  {
    farmer: principal,
    latitude: int,
    longitude: int,
    crop-type: uint,
    coverage-amount: uint,
    premium-paid: uint,
    start-block: uint,
    end-block: uint,
    active: bool,
    claimed: bool,
    weather-threshold-min: int,
    weather-threshold-max: int,
    protected-weather-types: (list 4 uint)
  }
)

(define-map weather-events
  { event-id: uint }
  {
    oracle: principal,
    latitude: int,
    longitude: int,
    weather-type: uint,
    measurement-value: int,
    block-height: uint,
    timestamp: uint
  }
)

(define-map policy-claims
  { policy-id: uint, event-id: uint }
  {
    payout-amount: uint,
    processed: bool,
    claim-block: uint
  }
)

(define-map farmer-policies
  { farmer: principal }
  { policy-ids: (list 50 uint) }
)

(define-map oracle-submissions
  { oracle: principal }
  { total-submissions: uint, last-submission-block: uint }
)

;; Read-only functions

(define-read-only (get-policy (policy-id uint))
  (map-get? policies { policy-id: policy-id })
)

(define-read-only (get-weather-event (event-id uint))
  (map-get? weather-events { event-id: event-id })
)

(define-read-only (get-policy-claim (policy-id uint) (event-id uint))
  (map-get? policy-claims { policy-id: policy-id, event-id: event-id })
)

(define-read-only (is-oracle-authorized (oracle principal))
  (default-to false (map-get? authorized-oracles oracle))
)

(define-read-only (get-farmer-policies (farmer principal))
  (default-to { policy-ids: (list) } (map-get? farmer-policies { farmer: farmer }))
)

(define-read-only (is-contract-paused)
  (var-get contract-paused)
)

(define-read-only (get-policy-counter)
  (var-get policy-counter)
)

(define-read-only (get-weather-event-counter)
  (var-get weather-event-counter)
)

(define-read-only (get-total-premiums-collected)
  (var-get total-premiums-collected)
)

(define-read-only (get-total-payouts-distributed)
  (var-get total-payouts-distributed)
)

(define-read-only (calculate-premium (coverage-amount uint) (crop-type uint) (duration-blocks uint))
  (let
    (
      (base-rate (var-get base-premium-rate))
      (crop-multiplier (get-crop-risk-multiplier crop-type))
      (duration-factor (/ duration-blocks u144))
      (premium (/ (* (* coverage-amount base-rate) crop-multiplier) u10000))
    )
    (* premium duration-factor)
  )
)

(define-read-only (get-crop-risk-multiplier (crop-type uint))
  (if (is-eq crop-type crop-wheat)
    u100
    (if (is-eq crop-type crop-corn)
      u120
      (if (is-eq crop-type crop-rice)
        u150
        (if (is-eq crop-type crop-soybeans)
          u110
          u130
        )
      )
    )
  )
)

(define-read-only (is-policy-active (policy-id uint))
  (match (get-policy policy-id)
    policy-data
      (and
        (get active policy-data)
        (>= stacks-block-height (get start-block policy-data))
        (<= stacks-block-height (get end-block policy-data))
        (not (get claimed policy-data))
      )
    false
  )
)

(define-read-only (check-coordinates-in-range (policy-lat int) (policy-lon int) (event-lat int) (event-lon int))
  (let
    (
      (lat-diff (if (> policy-lat event-lat) (- policy-lat event-lat) (- event-lat policy-lat)))
      (lon-diff (if (> policy-lon event-lon) (- policy-lon event-lon) (- event-lon policy-lon)))
      (max-distance 100)
    )
    (and (<= lat-diff max-distance) (<= lon-diff max-distance))
  )
)

;; Private functions

(define-private (add-policy-to-farmer (farmer principal) (policy-id uint))
  (let
    (
      (current-policies (get policy-ids (get-farmer-policies farmer)))
    )
    (map-set farmer-policies
      { farmer: farmer }
      { policy-ids: (unwrap-panic (as-max-len? (append current-policies policy-id) u50)) }
    )
  )
)

(define-private (calculate-payout-amount (coverage-amount uint) (threshold-min int) (threshold-max int) (actual-value int) (weather-type uint))
  (let
    (
      (is-drought (is-eq weather-type weather-type-drought))
      (is-flood (is-eq weather-type weather-type-flood))
      (is-temperature (is-eq weather-type weather-type-temperature))
      (is-storm (is-eq weather-type weather-type-storm))
      (threshold-breached
        (or
          (and is-drought (< actual-value threshold-min))
          (and is-flood (> actual-value threshold-max))
          (and is-temperature (or (< actual-value threshold-min) (> actual-value threshold-max)))
          (and is-storm (> actual-value threshold-max))
        )
      )
    )
    (if threshold-breached
      (let
        (
          (severity
            (if (or is-drought (and is-temperature (< actual-value threshold-min)))
              (if (> threshold-min actual-value) (- threshold-min actual-value) 0)
              (if (> actual-value threshold-max) (- actual-value threshold-max) 0)
            )
          )
          (severity-uint (to-uint severity))
          (payout-percentage (if (> severity-uint u50) u100 (+ u50 severity-uint)))
        )
        (/ (* coverage-amount payout-percentage) u100)
      )
      u0
    )
  )
)

;; Public functions

(define-public (purchase-policy 
    (latitude int) 
    (longitude int) 
    (crop-type uint) 
    (coverage-amount uint)
    (duration-blocks uint)
    (weather-threshold-min int)
    (weather-threshold-max int)
    (protected-types (list 4 uint))
  )
  (let
    (
      (policy-id (+ (var-get policy-counter) u1))
      (premium (calculate-premium coverage-amount crop-type duration-blocks))
      (start-block stacks-block-height)
      (end-block (+ stacks-block-height duration-blocks))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (and (>= latitude (- 90000)) (<= latitude 90000)) err-invalid-coordinates)
    (asserts! (and (>= longitude (- 180000)) (<= longitude 180000)) err-invalid-coordinates)
    (asserts! (and (>= coverage-amount (var-get min-coverage-amount)) 
                   (<= coverage-amount (var-get max-coverage-amount))) err-invalid-parameters)
    (asserts! (> duration-blocks u0) err-invalid-parameters)
    (asserts! (<= (len protected-types) u4) err-invalid-parameters)
    
    (try! (stx-transfer? premium tx-sender (as-contract tx-sender)))
    
    (map-set policies
      { policy-id: policy-id }
      {
        farmer: tx-sender,
        latitude: latitude,
        longitude: longitude,
        crop-type: crop-type,
        coverage-amount: coverage-amount,
        premium-paid: premium,
        start-block: start-block,
        end-block: end-block,
        active: true,
        claimed: false,
        weather-threshold-min: weather-threshold-min,
        weather-threshold-max: weather-threshold-max,
        protected-weather-types: protected-types
      }
    )
    
    (add-policy-to-farmer tx-sender policy-id)
    (var-set policy-counter policy-id)
    (var-set total-premiums-collected (+ (var-get total-premiums-collected) premium))
    
    (ok policy-id)
  )
)

(define-public (submit-weather-data
    (latitude int)
    (longitude int)
    (weather-type uint)
    (measurement-value int)
    (timestamp uint)
  )
  (let
    (
      (event-id (+ (var-get weather-event-counter) u1))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-oracle-authorized tx-sender) err-oracle-not-authorized)
    (asserts! (and (>= latitude (- 90000)) (<= latitude 90000)) err-invalid-coordinates)
    (asserts! (and (>= longitude (- 180000)) (<= longitude 180000)) err-invalid-coordinates)
    (asserts! (and (>= weather-type weather-type-drought) 
                   (<= weather-type weather-type-storm)) err-invalid-weather-type)
    
    (map-set weather-events
      { event-id: event-id }
      {
        oracle: tx-sender,
        latitude: latitude,
        longitude: longitude,
        weather-type: weather-type,
        measurement-value: measurement-value,
        block-height: stacks-block-height,
        timestamp: timestamp
      }
    )
    
    (match (map-get? oracle-submissions { oracle: tx-sender })
      oracle-data
        (map-set oracle-submissions
          { oracle: tx-sender }
          { 
            total-submissions: (+ (get total-submissions oracle-data) u1),
            last-submission-block: stacks-block-height
          }
        )
      (map-set oracle-submissions
        { oracle: tx-sender }
        { total-submissions: u1, last-submission-block: stacks-block-height }
      )
    )
    
    (var-set weather-event-counter event-id)
    (ok event-id)
  )
)

(define-public (process-claim (policy-id uint) (event-id uint))
  (let
    (
      (policy (unwrap! (get-policy policy-id) err-policy-not-found))
      (weather-event (unwrap! (get-weather-event event-id) err-invalid-parameters))
      (event-weather-type (get weather-type weather-event))
      (is-protected (is-some (index-of (get protected-weather-types policy) event-weather-type)))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-policy-active policy-id) err-policy-inactive)
    (asserts! (not (get claimed policy)) err-already-claimed)
    (asserts! is-protected err-invalid-weather-type)
    (asserts! (is-none (get-policy-claim policy-id event-id)) err-already-claimed)
    (asserts! (check-coordinates-in-range 
                (get latitude policy)
                (get longitude policy)
                (get latitude weather-event)
                (get longitude weather-event)) err-invalid-parameters)
    
    (let
      (
        (payout (calculate-payout-amount
                  (get coverage-amount policy)
                  (get weather-threshold-min policy)
                  (get weather-threshold-max policy)
                  (get measurement-value weather-event)
                  event-weather-type))
      )
      (asserts! (> payout u0) err-no-payout-due)
      
      (try! (as-contract (stx-transfer? payout tx-sender (get farmer policy))))
      
      (map-set policy-claims
        { policy-id: policy-id, event-id: event-id }
        {
          payout-amount: payout,
          processed: true,
          claim-block: stacks-block-height
        }
      )
      
      (map-set policies
        { policy-id: policy-id }
        (merge policy { claimed: true })
      )
      
      (var-set total-payouts-distributed (+ (var-get total-payouts-distributed) payout))
      
      (ok payout)
    )
  )
)

(define-public (deactivate-policy (policy-id uint))
  (let
    (
      (policy (unwrap! (get-policy policy-id) err-policy-not-found))
    )
    (asserts! (is-eq tx-sender (get farmer policy)) err-not-authorized)
    (asserts! (get active policy) err-policy-inactive)
    
    (map-set policies
      { policy-id: policy-id }
      (merge policy { active: false })
    )
    (ok true)
  )
)

;; Admin functions

(define-public (authorize-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-oracles oracle true)
    (ok true)
  )
)

(define-public (revoke-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-oracles oracle false)
    (ok true)
  )
)

(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused true)
    (ok true)
  )
)

(define-public (resume-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused false)
    (ok true)
  )
)

(define-public (update-coverage-limits (min-amount uint) (max-amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (< min-amount max-amount) err-invalid-parameters)
    (var-set min-coverage-amount min-amount)
    (var-set max-coverage-amount max-amount)
    (ok true)
  )
)

(define-public (update-base-premium-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-rate u0) err-invalid-parameters)
    (var-set base-premium-rate new-rate)
    (ok true)
  )
)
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

