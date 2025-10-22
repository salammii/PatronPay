;; PatronPay - Subscription Revenue Allocation System
;; Distributes membership fees to service providers

(define-constant ERR-UNAUTHORIZED-ACCESS (err u500))
(define-constant ERR-INVALID-PARAMETER (err u501))
(define-constant ERR-PROVIDER-OVERFLOW (err u502))
(define-constant ERR-INSUFFICIENT-FUNDS (err u503))
(define-constant ERR-INVALID-QUOTA (err u504))

(define-constant PLATFORM-ADMIN tx-sender)
(define-constant MAX-PROVIDERS u9)

(define-map service-providers
  { provider-id: uint }
  {
    account: principal,
    quota-percentage: uint,
    monthly-ceiling: uint,
    accumulated: uint,
    operational: bool
  }
)

(define-data-var provider-total uint u0)
(define-data-var subscription-pool uint u0)
(define-data-var lifetime-subscriptions uint u0)
(define-data-var disbursement-round uint u0)

(define-private (verify-quota (percentage uint))
  (and (> percentage u0) (<= percentage u10000))
)

(define-read-only (query-provider (provider-id uint))
  (map-get? service-providers { provider-id: provider-id })
)

(define-private (calculate-disbursement (provider-id uint) (pool-size uint))
  (match (map-get? service-providers { provider-id: provider-id })
    provider
    (let
      (
        (quota (get quota-percentage provider))
        (ceiling (get monthly-ceiling provider))
        (disbursement (/ (* pool-size quota) u10000))
      )
      (if (> disbursement ceiling) ceiling disbursement)
    )
    u0
  )
)

(define-private (transfer-to-provider (provider-id uint) (pool-size uint))
  (match (map-get? service-providers { provider-id: provider-id })
    provider
    (let
      (
        (account (get account provider))
        (accumulated (get accumulated provider))
        (payment (calculate-disbursement provider-id pool-size))
      )
      (if (and (get operational provider) (> payment u0))
        (begin
          (map-set service-providers
            { provider-id: provider-id }
            (merge provider { accumulated: (+ accumulated payment) })
          )
          (match (as-contract (stx-transfer? payment tx-sender account))
            success (ok payment)
            error (err error)
          )
        )
        (ok u0)
      )
    )
    (ok u0)
  )
)

(define-private (execute-cascade (pool-size uint))
  (let ((count (var-get provider-total)))
    (begin
      (if (> count u0) (try! (transfer-to-provider u1 pool-size)) u0)
      (if (> count u1) (try! (transfer-to-provider u2 pool-size)) u0)
      (if (> count u2) (try! (transfer-to-provider u3 pool-size)) u0)
      (if (> count u3) (try! (transfer-to-provider u4 pool-size)) u0)
      (if (> count u4) (try! (transfer-to-provider u5 pool-size)) u0)
      (if (> count u5) (try! (transfer-to-provider u6 pool-size)) u0)
      (if (> count u6) (try! (transfer-to-provider u7 pool-size)) u0)
      (if (> count u7) (try! (transfer-to-provider u8 pool-size)) u0)
      (if (> count u8) (try! (transfer-to-provider u9 pool-size)) u0)
      (ok true)
    )
  )
)

(define-public (register-provider (account principal) (quota-percentage uint) (monthly-ceiling uint))
  (let
    (
      (current (var-get provider-total))
      (new-provider-id (+ current u1))
    )
    (asserts! (is-eq tx-sender PLATFORM-ADMIN) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (< current MAX-PROVIDERS) ERR-PROVIDER-OVERFLOW)
    (asserts! (verify-quota quota-percentage) ERR-INVALID-QUOTA)
    (asserts! (> monthly-ceiling u0) ERR-INVALID-PARAMETER)
    
    (map-set service-providers
      { provider-id: new-provider-id }
      {
        account: account,
        quota-percentage: quota-percentage,
        monthly-ceiling: monthly-ceiling,
        accumulated: u0,
        operational: true
      }
    )
    
    (var-set provider-total new-provider-id)
    (ok new-provider-id)
  )
)

(define-public (modify-provider-status (provider-id uint) (operational bool))
  (match (map-get? service-providers { provider-id: provider-id })
    provider
    (begin
      (asserts! (is-eq tx-sender PLATFORM-ADMIN) ERR-UNAUTHORIZED-ACCESS)
      (map-set service-providers
        { provider-id: provider-id }
        (merge provider { operational: operational })
      )
      (ok true)
    )
    ERR-INVALID-PARAMETER
  )
)

(define-public (collect-subscriptions (amount uint))
  (begin
    (asserts! (> amount u0) ERR-INVALID-PARAMETER)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set lifetime-subscriptions (+ (var-get lifetime-subscriptions) amount))
    (var-set subscription-pool (+ (var-get subscription-pool) amount))
    (ok amount)
  )
)

(define-public (disburse-payments)
  (let
    (
      (pool (var-get subscription-pool))
      (round (+ (var-get disbursement-round) u1))
    )
    (asserts! (> pool u0) ERR-INSUFFICIENT-FUNDS)
    (try! (execute-cascade pool))
    (var-set disbursement-round round)
    (var-set subscription-pool u0)
    (ok round)
  )
)

(define-read-only (platform-metrics)
  {
    providers: (var-get provider-total),
    lifetime-subscriptions: (var-get lifetime-subscriptions),
    subscription-pool: (var-get subscription-pool),
    disbursement-round: (var-get disbursement-round)
  }
)

(define-read-only (all-providers)
  (map query-provider (list u1 u2 u3 u4 u5 u6 u7 u8 u9))
)