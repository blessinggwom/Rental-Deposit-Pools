(define-constant contract-owner tx-sender)

(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-insufficient-deposit (err u105))
(define-constant err-lease-active (err u106))
(define-constant err-lease-expired (err u107))
(define-constant err-already-refunded (err u108))
(define-constant err-conditions-not-met (err u109))

(define-data-var next-lease-id uint u1)

(define-map leases
  { lease-id: uint }
  {
    landlord: principal,
    tenant: principal,
    deposit-amount: uint,
    monthly-rent: uint,
    start-block: uint,
    end-block: uint,
    refund-conditions: {
      damage-assessment: bool,
      cleaning-complete: bool,
      keys-returned: bool,
      notice-given: bool
    },
    condition-status: {
      damage-assessment: bool,
      cleaning-complete: bool,
      keys-returned: bool,
      notice-given: bool
    },
    is-refunded: bool,
    refund-amount: uint
  }
)

(define-map user-leases
  { user: principal }
  { lease-ids: (list 50 uint) }
)

(define-private (get-next-lease-id)
  (let ((current-id (var-get next-lease-id)))
    (var-set next-lease-id (+ current-id u1))
    current-id
  )
)

(define-private (add-lease-to-user (user principal) (lease-id uint))
  (let ((existing-leases (default-to { lease-ids: (list) } (map-get? user-leases { user: user }))))
    (map-set user-leases 
      { user: user }
      { lease-ids: (unwrap-panic (as-max-len? (append (get lease-ids existing-leases) lease-id) u50)) }
    )
  )
)

(define-public (create-lease 
  (tenant principal)
  (deposit-amount uint)
  (monthly-rent uint)
  (lease-duration-blocks uint)
  (require-damage-assessment bool)
  (require-cleaning bool)
  (require-keys bool)
  (require-notice bool)
)
  (let (
    (lease-id (get-next-lease-id))
    (start-block stacks-block-height)
    (end-block (+ stacks-block-height lease-duration-blocks))
  )
    (asserts! (> deposit-amount u0) err-invalid-amount)
    (asserts! (> monthly-rent u0) err-invalid-amount)
    (asserts! (> lease-duration-blocks u0) err-invalid-amount)
    
    (try! (stx-transfer? deposit-amount tenant (as-contract tx-sender)))
    
    (map-set leases
      { lease-id: lease-id }
      {
        landlord: tx-sender,
        tenant: tenant,
        deposit-amount: deposit-amount,
        monthly-rent: monthly-rent,
        start-block: start-block,
        end-block: end-block,
        refund-conditions: {
          damage-assessment: require-damage-assessment,
          cleaning-complete: require-cleaning,
          keys-returned: require-keys,
          notice-given: require-notice
        },
        condition-status: {
          damage-assessment: (not require-damage-assessment),
          cleaning-complete: (not require-cleaning),
          keys-returned: (not require-keys),
          notice-given: (not require-notice)
        },
        is-refunded: false,
        refund-amount: u0
      }
    )
    
    (add-lease-to-user tx-sender lease-id)
    (add-lease-to-user tenant lease-id)
    
    (ok lease-id)
  )
)

(define-public (update-damage-assessment (lease-id uint) (no-damage bool))
  (let ((lease-data (unwrap! (map-get? leases { lease-id: lease-id }) err-not-found)))
    (asserts! (is-eq tx-sender (get landlord lease-data)) err-unauthorized)
    (asserts! (get damage-assessment (get refund-conditions lease-data)) err-conditions-not-met)
    (asserts! (not (get is-refunded lease-data)) err-already-refunded)
    
    (map-set leases
      { lease-id: lease-id }
      (merge lease-data {
        condition-status: (merge (get condition-status lease-data) {
          damage-assessment: no-damage
        })
      })
    )
    (ok true)
  )
)

(define-public (update-cleaning-status (lease-id uint) (is-clean bool))
  (let ((lease-data (unwrap! (map-get? leases { lease-id: lease-id }) err-not-found)))
    (asserts! (is-eq tx-sender (get landlord lease-data)) err-unauthorized)
    (asserts! (get cleaning-complete (get refund-conditions lease-data)) err-conditions-not-met)
    (asserts! (not (get is-refunded lease-data)) err-already-refunded)
    
    (map-set leases
      { lease-id: lease-id }
      (merge lease-data {
        condition-status: (merge (get condition-status lease-data) {
          cleaning-complete: is-clean
        })
      })
    )
    (ok true)
  )
)

(define-public (update-keys-status (lease-id uint) (keys-returned bool))
  (let ((lease-data (unwrap! (map-get? leases { lease-id: lease-id }) err-not-found)))
    (asserts! (is-eq tx-sender (get landlord lease-data)) err-unauthorized)
    (asserts! (get keys-returned (get refund-conditions lease-data)) err-conditions-not-met)
    (asserts! (not (get is-refunded lease-data)) err-already-refunded)
    
    (map-set leases
      { lease-id: lease-id }
      (merge lease-data {
        condition-status: (merge (get condition-status lease-data) {
          keys-returned: keys-returned
        })
      })
    )
    (ok true)
  )
)

(define-public (give-notice (lease-id uint))
  (let ((lease-data (unwrap! (map-get? leases { lease-id: lease-id }) err-not-found)))
    (asserts! (or (is-eq tx-sender (get tenant lease-data)) (is-eq tx-sender (get landlord lease-data))) err-unauthorized)
    (asserts! (get notice-given (get refund-conditions lease-data)) err-conditions-not-met)
    (asserts! (not (get is-refunded lease-data)) err-already-refunded)
    
    (map-set leases
      { lease-id: lease-id }
      (merge lease-data {
        condition-status: (merge (get condition-status lease-data) {
          notice-given: true
        })
      })
    )
    (ok true)
  )
)

(define-private (all-conditions-met (condition-status { damage-assessment: bool, cleaning-complete: bool, keys-returned: bool, notice-given: bool }))
  (and 
    (get damage-assessment condition-status)
    (get cleaning-complete condition-status)
    (get keys-returned condition-status)
    (get notice-given condition-status)
  )
)

(define-public (process-refund (lease-id uint))
  (let ((lease-data (unwrap! (map-get? leases { lease-id: lease-id }) err-not-found)))
    (asserts! (>= stacks-block-height (get end-block lease-data)) err-lease-active)
    (asserts! (not (get is-refunded lease-data)) err-already-refunded)
    (asserts! (all-conditions-met (get condition-status lease-data)) err-conditions-not-met)
    
    (let ((refund-amount (get deposit-amount lease-data)))
      (try! (as-contract (stx-transfer? refund-amount tx-sender (get tenant lease-data))))
      
      (map-set leases
        { lease-id: lease-id }
        (merge lease-data {
          is-refunded: true,
          refund-amount: refund-amount
        })
      )
      (ok refund-amount)
    )
  )
)

(define-public (force-refund (lease-id uint) (refund-amount uint))
  (let ((lease-data (unwrap! (map-get? leases { lease-id: lease-id }) err-not-found)))
    (asserts! (is-eq tx-sender (get landlord lease-data)) err-unauthorized)
    (asserts! (not (get is-refunded lease-data)) err-already-refunded)
    (asserts! (<= refund-amount (get deposit-amount lease-data)) err-invalid-amount)
    
    (if (> refund-amount u0)
      (try! (as-contract (stx-transfer? refund-amount tx-sender (get tenant lease-data))))
      true
    )
    
    (map-set leases
      { lease-id: lease-id }
      (merge lease-data {
        is-refunded: true,
        refund-amount: refund-amount
      })
    )
    (ok refund-amount)
  )
)

(define-read-only (get-lease (lease-id uint))
  (map-get? leases { lease-id: lease-id })
)

(define-read-only (get-user-leases (user principal))
  (map-get? user-leases { user: user })
)

(define-read-only (get-contract-balance)
  (stx-get-balance (as-contract tx-sender))
)

(define-read-only (check-refund-eligibility (lease-id uint))
  (match (map-get? leases { lease-id: lease-id })
    lease-data
      (ok {
        lease-ended: (>= stacks-block-height (get end-block lease-data)),
        conditions-met: (all-conditions-met (get condition-status lease-data)),
        already-refunded: (get is-refunded lease-data),
        eligible: (and 
          (>= stacks-block-height (get end-block lease-data))
          (all-conditions-met (get condition-status lease-data))
          (not (get is-refunded lease-data))
        )
      })
    err-not-found
  )
)
