;; title: quality-rewards
;; version: 1.0.0
;; summary: Rewards weighted by cross-probe consistency
;; description: Manages reward distribution based on data quality and consistency metrics

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-INSUFFICIENT-FUNDS (err u201))
(define-constant ERR-OPERATOR-NOT-FOUND (err u202))
(define-constant ERR-REWARD-CLAIMED (err u203))
(define-constant ERR-NO-REWARDS (err u204))
(define-constant ERR-INVALID-SCORE (err u205))
(define-constant ERR-POOL-NOT-INITIALIZED (err u206))
(define-constant ERR-INVALID-PERIOD (err u207))

(define-constant MAX-QUALITY-SCORE u100)
(define-constant REWARD-PERIOD-BLOCKS u144) ;; ~24 hours
(define-constant TOP-TIER-THRESHOLD u75)
(define-constant MID-TIER-THRESHOLD u50)

;; Reward distribution percentages (basis points)
(define-constant TOP-TIER-SHARE u6000) ;; 60%
(define-constant MID-TIER-SHARE u3500) ;; 35%
(define-constant LOW-TIER-SHARE u500)  ;; 5%

;; Data Variables
(define-data-var reward-pool-balance uint u0)
(define-data-var current-period uint u0)
(define-data-var total-quality-score uint u0)
(define-data-var operators-in-period uint u0)

;; Data Maps
(define-map quality-scores
  { operator: principal, period: uint }
  {
    score: uint,
    submissions: uint,
    consistency-rating: uint,
    calculated-at: uint
  }
)

(define-map operator-rewards
  { operator: principal, period: uint }
  {
    reward-amount: uint,
    claimed: bool,
    tier: (string-ascii 10)
  }
)

(define-map period-stats
  uint
  {
    total-pool: uint,
    distributed: uint,
    top-tier-count: uint,
    mid-tier-count: uint,
    low-tier-count: uint,
    finalized: bool
  }
)

(define-map operator-history
  principal
  {
    total-earned: uint,
    periods-active: uint,
    average-score: uint,
    total-claimed: uint
  }
)

;; Private Functions
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (calculate-tier (score uint))
  (if (>= score TOP-TIER-THRESHOLD)
    "top"
    (if (>= score MID-TIER-THRESHOLD)
      "mid"
      "low"
    )
  )
)

(define-private (get-tier-share (tier (string-ascii 10)))
  (if (is-eq tier "top")
    TOP-TIER-SHARE
    (if (is-eq tier "mid")
      MID-TIER-SHARE
      LOW-TIER-SHARE
    )
  )
)

;; Public Functions

;; Initialize reward pool for a period
(define-public (initialize-pool (amount uint))
  (let
    (
      (period (var-get current-period))
    )
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    
    ;; Transfer funds to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update pool balance
    (var-set reward-pool-balance (+ (var-get reward-pool-balance) amount))
    
    ;; Initialize period stats
    (map-set period-stats period {
      total-pool: amount,
      distributed: u0,
      top-tier-count: u0,
      mid-tier-count: u0,
      low-tier-count: u0,
      finalized: false
    })
    
    (ok amount)
  )
)

;; Submit quality score for an operator
(define-public (submit-quality-score (operator principal) (score uint) (submissions uint) (consistency-rating uint))
  (let
    (
      (period (var-get current-period))
    )
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (<= score MAX-QUALITY-SCORE) ERR-INVALID-SCORE)
    (asserts! (<= consistency-rating MAX-QUALITY-SCORE) ERR-INVALID-SCORE)
    
    ;; Store quality score
    (map-set quality-scores
      { operator: operator, period: period }
      {
        score: score,
        submissions: submissions,
        consistency-rating: consistency-rating,
        calculated-at: stacks-block-height
      }
    )
    
    ;; Update totals
    (var-set total-quality-score (+ (var-get total-quality-score) score))
    (var-set operators-in-period (+ (var-get operators-in-period) u1))
    
    (ok true)
  )
)

;; Calculate and assign rewards for an operator
(define-public (calculate-reward (operator principal))
  (let
    (
      (period (var-get current-period))
      (quality-data (unwrap! (map-get? quality-scores { operator: operator, period: period }) ERR-OPERATOR-NOT-FOUND))
      (period-data (unwrap! (map-get? period-stats period) ERR-POOL-NOT-INITIALIZED))
      (score (get score quality-data))
      (tier (calculate-tier score))
      (tier-share (get-tier-share tier))
      (total-pool (get total-pool period-data))
      (tier-pool (/ (* total-pool tier-share) u10000))
      (operator-count (var-get operators-in-period))
      (reward-amount (if (> operator-count u0)
        (/ tier-pool operator-count)
        u0
      ))
    )
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (not (get finalized period-data)) ERR-INVALID-PERIOD)
    
    ;; Store reward allocation
    (map-set operator-rewards
      { operator: operator, period: period }
      {
        reward-amount: reward-amount,
        claimed: false,
        tier: tier
      }
    )
    
    (ok reward-amount)
  )
)

;; Claim rewards for a period
(define-public (claim-rewards (period uint))
  (let
    (
      (caller tx-sender)
      (reward-data (unwrap! (map-get? operator-rewards { operator: caller, period: period }) ERR-NO-REWARDS))
      (reward-amount (get reward-amount reward-data))
      (history (default-to 
        { total-earned: u0, periods-active: u0, average-score: u0, total-claimed: u0 }
        (map-get? operator-history caller)
      ))
    )
    (asserts! (not (get claimed reward-data)) ERR-REWARD-CLAIMED)
    (asserts! (> reward-amount u0) ERR-NO-REWARDS)
    (asserts! (>= (var-get reward-pool-balance) reward-amount) ERR-INSUFFICIENT-FUNDS)
    
    ;; Transfer rewards
    (try! (as-contract (stx-transfer? reward-amount tx-sender caller)))
    
    ;; Mark as claimed
    (map-set operator-rewards
      { operator: caller, period: period }
      (merge reward-data { claimed: true })
    )
    
    ;; Update history
    (map-set operator-history caller {
      total-earned: (+ (get total-earned history) reward-amount),
      periods-active: (+ (get periods-active history) u1),
      average-score: (get average-score history),
      total-claimed: (+ (get total-claimed history) reward-amount)
    })
    
    ;; Update pool balance
    (var-set reward-pool-balance (- (var-get reward-pool-balance) reward-amount))
    
    (ok reward-amount)
  )
)

;; Finalize period and move to next
(define-public (finalize-period)
  (let
    (
      (period (var-get current-period))
      (period-data (unwrap! (map-get? period-stats period) ERR-POOL-NOT-INITIALIZED))
    )
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    
    ;; Mark period as finalized
    (map-set period-stats period
      (merge period-data { finalized: true })
    )
    
    ;; Move to next period
    (var-set current-period (+ period u1))
    (var-set total-quality-score u0)
    (var-set operators-in-period u0)
    
    (ok (+ period u1))
  )
)

;; Emergency withdraw (only owner)
(define-public (emergency-withdraw (amount uint))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (<= amount (var-get reward-pool-balance)) ERR-INSUFFICIENT-FUNDS)
    
    (try! (as-contract (stx-transfer? amount tx-sender CONTRACT-OWNER)))
    (var-set reward-pool-balance (- (var-get reward-pool-balance) amount))
    
    (ok amount)
  )
)

;; Read-Only Functions

(define-read-only (get-quality-score (operator principal) (period uint))
  (map-get? quality-scores { operator: operator, period: period })
)

(define-read-only (get-operator-reward (operator principal) (period uint))
  (map-get? operator-rewards { operator: operator, period: period })
)

(define-read-only (get-period-stats (period uint))
  (map-get? period-stats period)
)

(define-read-only (get-operator-history (operator principal))
  (map-get? operator-history operator)
)

(define-read-only (get-current-period)
  (ok (var-get current-period))
)

(define-read-only (get-pool-balance)
  (ok (var-get reward-pool-balance))
)

(define-read-only (get-period-operators)
  (ok (var-get operators-in-period))
)

