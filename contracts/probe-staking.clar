;; title: probe-staking
;; version: 1.0.0
;; summary: Staked operators submit calibrated readings
;; description: Manages operator registration, staking, and soil moisture reading submissions

;;Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INSUFFICIENT-STAKE (err u101))
(define-constant ERR-OPERATOR-EXISTS (err u102))
(define-constant ERR-OPERATOR-NOT-FOUND (err u103))
(define-constant ERR-INVALID-MOISTURE (err u104))
(define-constant ERR-INVALID-COORDINATES (err u105))
(define-constant ERR-PAUSED (err u106))
(define-constant ERR-INSUFFICIENT-BALANCE (err u107))
(define-constant ERR-NOTHING-TO-WITHDRAW (err u108))

(define-constant MIN-STAKE u1000000000) ;; 1000 STX in micro-STX
(define-constant MAX-MOISTURE u100)
(define-constant MAX-COORDINATE u36000000) ;; Max lat/lon * 100000 for precision

;; Data Variables
(define-data-var contract-paused bool false)
(define-data-var total-operators uint u0)
(define-data-var total-readings uint u0)

;; Data Maps
(define-map operators
  principal
  {
    stake-amount: uint,
    latitude: int,
    longitude: int,
    registered-at: uint,
    total-submissions: uint,
    slashed-amount: uint,
    active: bool
  }
)

(define-map readings
  uint
  {
    operator: principal,
    moisture-level: uint,
    latitude: int,
    longitude: int,
    block-height: uint,
    timestamp: uint
  }
)

(define-map operator-readings
  { operator: principal, index: uint }
  uint
)

;; Private Functions
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-valid-moisture (moisture uint))
  (<= moisture MAX-MOISTURE)
)

(define-private (is-valid-coordinate (coord int))
  (and 
    (>= coord (* -1 (to-int MAX-COORDINATE)))
    (<= coord (to-int MAX-COORDINATE))
  )
)

;; Public Functions

;; Register as an operator by staking STX
(define-public (register-operator (latitude int) (longitude int))
  (let
    (
      (caller tx-sender)
      (stake-amount MIN-STAKE)
    )
    (asserts! (not (var-get contract-paused)) ERR-PAUSED)
    (asserts! (is-none (map-get? operators caller)) ERR-OPERATOR-EXISTS)
    (asserts! (is-valid-coordinate latitude) ERR-INVALID-COORDINATES)
    (asserts! (is-valid-coordinate longitude) ERR-INVALID-COORDINATES)
    
    ;; Transfer stake to contract
    (try! (stx-transfer? stake-amount caller (as-contract tx-sender)))
    
    ;; Register operator
    (map-set operators caller {
      stake-amount: stake-amount,
      latitude: latitude,
      longitude: longitude,
      registered-at: stacks-block-height,
      total-submissions: u0,
      slashed-amount: u0,
      active: true
    })
    
    (var-set total-operators (+ (var-get total-operators) u1))
    (ok true)
  )
)

;; Increase stake amount
(define-public (increase-stake (additional-amount uint))
  (let
    (
      (caller tx-sender)
      (operator-data (unwrap! (map-get? operators caller) ERR-OPERATOR-NOT-FOUND))
      (new-stake (+ (get stake-amount operator-data) additional-amount))
    )
    (asserts! (not (var-get contract-paused)) ERR-PAUSED)
    (asserts! (get active operator-data) ERR-NOT-AUTHORIZED)
    
    ;; Transfer additional stake
    (try! (stx-transfer? additional-amount caller (as-contract tx-sender)))
    
    ;; Update stake amount
    (map-set operators caller
      (merge operator-data { stake-amount: new-stake })
    )
    
    (ok new-stake)
  )
)

;; Submit a soil moisture reading
(define-public (submit-reading (moisture-level uint) (latitude int) (longitude int))
  (let
    (
      (caller tx-sender)
      (operator-data (unwrap! (map-get? operators caller) ERR-OPERATOR-NOT-FOUND))
      (reading-id (var-get total-readings))
      (submission-count (get total-submissions operator-data))
    )
    (asserts! (not (var-get contract-paused)) ERR-PAUSED)
    (asserts! (get active operator-data) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-moisture moisture-level) ERR-INVALID-MOISTURE)
    (asserts! (is-valid-coordinate latitude) ERR-INVALID-COORDINATES)
    (asserts! (is-valid-coordinate longitude) ERR-INVALID-COORDINATES)
    
    ;; Store reading
    (map-set readings reading-id {
      operator: caller,
      moisture-level: moisture-level,
      latitude: latitude,
      longitude: longitude,
      block-height: stacks-block-height,
      timestamp: stacks-block-height
    })
    
    ;; Link reading to operator
    (map-set operator-readings
      { operator: caller, index: submission-count }
      reading-id
    )
    
    ;; Update operator stats
    (map-set operators caller
      (merge operator-data { total-submissions: (+ submission-count u1) })
    )
    
    (var-set total-readings (+ reading-id u1))
    (ok reading-id)
  )
)

;; Slash operator stake (only contract owner)
(define-public (slash-operator (operator principal) (slash-amount uint))
  (let
    (
      (operator-data (unwrap! (map-get? operators operator) ERR-OPERATOR-NOT-FOUND))
      (current-stake (get stake-amount operator-data))
      (total-slashed (+ (get slashed-amount operator-data) slash-amount))
    )
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (<= slash-amount current-stake) ERR-INSUFFICIENT-STAKE)
    
    ;; Update operator with slash
    (map-set operators operator
      (merge operator-data {
        stake-amount: (- current-stake slash-amount),
        slashed-amount: total-slashed
      })
    )
    
    (ok total-slashed)
  )
)

;; Withdraw stake and exit network
(define-public (withdraw-stake)
  (let
    (
      (caller tx-sender)
      (operator-data (unwrap! (map-get? operators caller) ERR-OPERATOR-NOT-FOUND))
      (stake-amount (get stake-amount operator-data))
    )
    (asserts! (not (var-get contract-paused)) ERR-PAUSED)
    (asserts! (> stake-amount u0) ERR-NOTHING-TO-WITHDRAW)
    
    ;; Transfer stake back to operator
    (try! (as-contract (stx-transfer? stake-amount tx-sender caller)))
    
    ;; Deactivate operator
    (map-set operators caller
      (merge operator-data {
        stake-amount: u0,
        active: false
      })
    )
    
    (ok stake-amount)
  )
)

;; Toggle contract pause (only owner)
(define-public (set-paused (paused bool))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (var-set contract-paused paused)
    (ok paused)
  )
)

;; Read-Only Functions

(define-read-only (get-operator-info (operator principal))
  (map-get? operators operator)
)

(define-read-only (get-reading (reading-id uint))
  (map-get? readings reading-id)
)

(define-read-only (get-operator-reading (operator principal) (index uint))
  (map-get? operator-readings { operator: operator, index: index })
)

(define-read-only (get-total-operators)
  (ok (var-get total-operators))
)

(define-read-only (get-total-readings)
  (ok (var-get total-readings))
)

(define-read-only (is-paused)
  (ok (var-get contract-paused))
)

(define-read-only (get-min-stake)
  (ok MIN-STAKE)
)

