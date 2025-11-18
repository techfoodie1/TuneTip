;; TuneTip - Micropayments for Independent Musicians and Podcast Creators
;; A simple tipping contract on Stacks blockchain

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-unauthorized (err u100))
(define-constant err-invalid-amount (err u101))
(define-constant err-creator-not-found (err u102))
(define-constant err-transfer-failed (err u103))
(define-constant min-tip-amount u1000) ;; 0.001 STX in microSTX

;; Data Variables
(define-data-var platform-fee-percentage uint u5) ;; 5% platform fee

;; Data Maps
(define-map creators
  principal
  {
    name: (string-ascii 50),
    description: (string-ascii 200),
    total-tips-received: uint,
    tip-count: uint,
    active: bool
  }
)

(define-map tips
  uint
  {
    tipper: principal,
    creator: principal,
    amount: uint,
    timestamp: uint
  }
)

(define-data-var tip-nonce uint u0)

;; Read-only functions

(define-read-only (get-creator (creator principal))
  (map-get? creators creator)
)

(define-read-only (get-tip (tip-id uint))
  (map-get? tips tip-id)
)

(define-read-only (get-platform-fee-percentage)
  (ok (var-get platform-fee-percentage))
)

(define-read-only (calculate-fee (amount uint))
  (/ (* amount (var-get platform-fee-percentage)) u100)
)

(define-read-only (get-creator-earnings (creator principal))
  (match (map-get? creators creator)
    creator-data (ok (get total-tips-received creator-data))
    (err err-creator-not-found)
  )
)

;; Public functions

;; Register as a creator
(define-public (register-creator (name (string-ascii 50)) (description (string-ascii 200)))
  (begin
    (map-set creators tx-sender
      {
        name: name,
        description: description,
        total-tips-received: u0,
        tip-count: u0,
        active: true
      }
    )
    (ok true)
  )
)

;; Update creator profile
(define-public (update-creator-profile (name (string-ascii 50)) (description (string-ascii 200)))
  (match (map-get? creators tx-sender)
    creator-data
      (begin
        (map-set creators tx-sender
          (merge creator-data {
            name: name,
            description: description
          })
        )
        (ok true)
      )
    (err err-creator-not-found)
  )
)

;; Send a tip to a creator
(define-public (send-tip (creator principal) (amount uint))
  (let
    (
      (tip-id (var-get tip-nonce))
      (platform-fee (calculate-fee amount))
      (creator-amount (- amount platform-fee))
    )
    ;; Validate amount
    (asserts! (>= amount min-tip-amount) err-invalid-amount)
    
    ;; Check creator exists and is active
    (match (map-get? creators creator)
      creator-data
        (begin
          (asserts! (get active creator-data) err-creator-not-found)
          
          ;; Transfer tip amount from tipper to creator
          (unwrap! (stx-transfer? creator-amount tx-sender creator) err-transfer-failed)
          
          ;; Transfer platform fee to contract owner
          (unwrap! (stx-transfer? platform-fee tx-sender contract-owner) err-transfer-failed)
          
          ;; Update creator stats
          (map-set creators creator
            (merge creator-data {
              total-tips-received: (+ (get total-tips-received creator-data) creator-amount),
              tip-count: (+ (get tip-count creator-data) u1)
            })
          )
          
          ;; Record the tip
          (map-set tips tip-id
            {
              tipper: tx-sender,
              creator: creator,
              amount: creator-amount,
              timestamp: stacks-block-height
            }
          )
          
          ;; Increment tip nonce
          (var-set tip-nonce (+ tip-id u1))
          
          (ok tip-id)
        )
      err-creator-not-found
    )
  )
)

;; Toggle creator active status (only creator can do this)
(define-public (toggle-active-status)
  (match (map-get? creators tx-sender)
    creator-data
      (begin
        (map-set creators tx-sender
          (merge creator-data {
            active: (not (get active creator-data))
          })
        )
        (ok true)
      )
    (err err-creator-not-found)
  )
)

;; Admin function to update platform fee (only contract owner)
(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (<= new-fee u20) err-invalid-amount) ;; Max 20% fee
    (var-set platform-fee-percentage new-fee)
    (ok true)
  )
)