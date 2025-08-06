;; InkBlock - Blockchain-based Digital Library Subscription Smart Contract
;; Manages reading subscriptions with block-height based access tracking

;; Constants
(define-constant LIBRARIAN tx-sender)
(define-constant ERR_ACCESS_DENIED (err u200))
(define-constant ERR_INVALID_READING_PERIOD (err u201))
(define-constant ERR_INSUFFICIENT_FUNDS (err u202))
(define-constant ERR_SUBSCRIPTION_ACTIVE (err u203))
(define-constant ERR_NO_SUBSCRIPTION (err u204))
(define-constant ERR_SUBSCRIPTION_EXPIRED (err u205))
(define-constant ERR_INVALID_PLAN (err u206))

;; Data Variables
(define-data-var head-librarian principal tx-sender)
(define-data-var next-reader-id uint u1)

;; Data Maps
(define-map reading-plans
  { plan-id: uint }
  {
    label: (string-ascii 64),
    rate-per-block: uint,
    min-subscription: uint,
    max-subscription: uint,
    enabled: bool
  }
)

(define-map reader-records
  { reader: principal }
  {
    reader-id: uint,
    plan-id: uint,
    subscription-start: uint,
    subscription-end: uint,
    auto-extend: bool,
    total-paid: uint
  }
)

(define-map library-registry
  { reader-id: uint }
  {
    reader: principal,
    plan-id: uint,
    subscription-start: uint,
    subscription-end: uint,
    auto-extend: bool,
    total-paid: uint,
    access-granted: bool
  }
)

;; Initialize default reading plans
(map-set reading-plans
  { plan-id: u1 }
  {
    label: "Basic Reader",
    rate-per-block: u8,
    min-subscription: u4320,    ;; ~30 days
    max-subscription: u52560,   ;; ~365 days
    enabled: true
  }
)

(map-set reading-plans
  { plan-id: u2 }
  {
    label: "Premium Scholar",
    rate-per-block: u20,
    min-subscription: u4320,
    max-subscription: u52560,
    enabled: true
  }
)

;; Read-only functions

(define-read-only (get-reading-plan (plan-id uint))
  (map-get? reading-plans { plan-id: plan-id })
)

(define-read-only (get-reader-record (reader principal))
  (map-get? reader-records { reader: reader })
)

(define-read-only (get-library-entry (reader-id uint))
  (map-get? library-registry { reader-id: reader-id })
)

(define-read-only (has-library-access (reader principal))
  (match (map-get? reader-records { reader: reader })
    record (>= (get subscription-end record) stacks-block-height)
    false
  )
)

(define-read-only (get-reading-blocks-left (reader principal))
  (match (map-get? reader-records { reader: reader })
    record 
      (if (>= (get subscription-end record) stacks-block-height)
        (some (- (get subscription-end record) stacks-block-height))
        (some u0)
      )
    none
  )
)

(define-read-only (calculate-subscription-fee (plan-id uint) (reading-blocks uint))
  (match (map-get? reading-plans { plan-id: plan-id })
    plan 
      (if (and (>= reading-blocks (get min-subscription plan))
               (<= reading-blocks (get max-subscription plan))
               (get enabled plan))
        (ok (* (get rate-per-block plan) reading-blocks))
        ERR_INVALID_READING_PERIOD
      )
    ERR_INVALID_PLAN
  )
)

(define-read-only (get-head-librarian)
  (var-get head-librarian)
)

;; Public functions

(define-public (join-library (plan-id uint) (reading-blocks uint) (auto-extend bool))
  (let (
    (reader tx-sender)
    (current-block stacks-block-height)
    (reader-id (var-get next-reader-id))
  )
    ;; Check if reader already has active subscription
    (asserts! (not (has-library-access reader)) ERR_SUBSCRIPTION_ACTIVE)
    
    ;; Validate plan and calculate fee
    (match (calculate-subscription-fee plan-id reading-blocks)
      ok-value (let ((total-fee ok-value))
        ;; Create reader record
        (map-set reader-records
          { reader: reader }
          {
            reader-id: reader-id,
            plan-id: plan-id,
            subscription-start: current-block,
            subscription-end: (+ current-block reading-blocks),
            auto-extend: auto-extend,
            total-paid: total-fee
          }
        )
        
        ;; Create library registry entry
        (map-set library-registry
          { reader-id: reader-id }
          {
            reader: reader,
            plan-id: plan-id,
            subscription-start: current-block,
            subscription-end: (+ current-block reading-blocks),
            auto-extend: auto-extend,
            total-paid: total-fee,
            access-granted: true
          }
        )
        
        ;; Increment reader ID counter
        (var-set next-reader-id (+ reader-id u1))
        
        ;; Transfer subscription fee
        (try! (stx-transfer? total-fee reader (var-get head-librarian)))
        
        (ok reader-id)
      )
      err-value (err err-value)
    )
  )
)

(define-public (extend-reading-time (additional-blocks uint))
  (let (
    (reader tx-sender)
  )
    (match (map-get? reader-records { reader: reader })
      record
      (let (
        (plan-id (get plan-id record))
        (current-end (get subscription-end record))
        (new-end (+ current-end additional-blocks))
      )
        ;; Calculate additional fee
        (match (calculate-subscription-fee plan-id additional-blocks)
          ok-value (let ((additional-fee ok-value))
            ;; Update reader record
            (map-set reader-records
              { reader: reader }
              (merge record {
                subscription-end: new-end,
                total-paid: (+ (get total-paid record) additional-fee)
              })
            )
            
            ;; Update library registry
            (map-set library-registry
              { reader-id: (get reader-id record) }
              (merge (unwrap-panic (map-get? library-registry { reader-id: (get reader-id record) })) {
                subscription-end: new-end,
                total-paid: (+ (get total-paid record) additional-fee)
              })
            )
            
            ;; Transfer additional fee
            (try! (stx-transfer? additional-fee reader (var-get head-librarian)))
            
            (ok new-end)
          )
          err-value (err err-value)
        )
      )
      ERR_NO_SUBSCRIPTION
    )
  )
)

(define-public (leave-library)
  (let (
    (reader tx-sender)
  )
    (match (map-get? reader-records { reader: reader })
      record
      (begin
        ;; Revoke library access
        (map-set library-registry
          { reader-id: (get reader-id record) }
          (merge (unwrap-panic (map-get? library-registry { reader-id: (get reader-id record) })) {
            access-granted: false,
            auto-extend: false
          })
        )
        
        ;; Update reader record
        (map-set reader-records
          { reader: reader }
          (merge record {
            auto-extend: false,
            subscription-end: stacks-block-height  ;; End immediately
          })
        )
        
        (ok true)
      )
      ERR_NO_SUBSCRIPTION
    )
  )
)

(define-public (toggle-auto-extension)
  (let (
    (reader tx-sender)
  )
    (match (map-get? reader-records { reader: reader })
      record
      (let (
        (new-auto-extend (not (get auto-extend record)))
      )
        ;; Update reader record
        (map-set reader-records
          { reader: reader }
          (merge record { auto-extend: new-auto-extend })
        )
        
        ;; Update library registry
        (map-set library-registry
          { reader-id: (get reader-id record) }
          (merge (unwrap-panic (map-get? library-registry { reader-id: (get reader-id record) })) {
            auto-extend: new-auto-extend
          })
        )
        
        (ok new-auto-extend)
      )
      ERR_NO_SUBSCRIPTION
    )
  )
)

;; Admin functions

(define-public (create-reading-plan (label (string-ascii 64)) (rate-per-block uint) (min-subscription uint) (max-subscription uint))
  (let (
    (plan-id (+ u2 (len (list (get-reading-plan u1) (get-reading-plan u2)))))
  )
    (asserts! (is-eq tx-sender (var-get head-librarian)) ERR_ACCESS_DENIED)
    
    (map-set reading-plans
      { plan-id: plan-id }
      {
        label: label,
        rate-per-block: rate-per-block,
        min-subscription: min-subscription,
        max-subscription: max-subscription,
        enabled: true
      }
    )
    
    (ok plan-id)
  )
)

(define-public (update-reading-plan (plan-id uint) (label (string-ascii 64)) (rate-per-block uint) (min-subscription uint) (max-subscription uint) (enabled bool))
  (begin
    (asserts! (is-eq tx-sender (var-get head-librarian)) ERR_ACCESS_DENIED)
    (asserts! (is-some (map-get? reading-plans { plan-id: plan-id })) ERR_INVALID_PLAN)
    
    (map-set reading-plans
      { plan-id: plan-id }
      {
        label: label,
        rate-per-block: rate-per-block,
        min-subscription: min-subscription,
        max-subscription: max-subscription,
        enabled: enabled
      }
    )
    
    (ok true)
  )
)

(define-public (transfer-library-authority (new-librarian principal))
  (begin
    (asserts! (is-eq tx-sender (var-get head-librarian)) ERR_ACCESS_DENIED)
    (var-set head-librarian new-librarian)
    (ok true)
  )
)