;; TruthBazaar - Decentralized Prediction Marketplace
;; A peer-to-peer trading platform for future event outcomes

;; Constants
(define-constant PROTOCOL_OWNER tx-sender)
(define-constant ERR_ACCESS_DENIED (err u301))
(define-constant ERR_LISTING_NOT_FOUND (err u302))
(define-constant ERR_TRADING_CLOSED (err u303))
(define-constant ERR_TRADING_ACTIVE (err u304))
(define-constant ERR_BALANCE_TOO_LOW (err u305))
(define-constant ERR_INVALID_SIDE (err u306))
(define-constant ERR_LISTING_FINALIZED (err u307))
(define-constant ERR_NO_TRADE_RECORD (err u308))

;; State Variables
(define-data-var listing-counter uint u0)
(define-data-var commission-rate uint u200) ;; 2% fee in basis points

;; Data Maps
(define-map listings
  { listing-id: uint }
  {
    question: (string-ascii 256),
    details: (string-ascii 1024),
    merchant: principal,
    close-block: uint,
    settle-block: uint,
    result: (optional uint), ;; 0 = FALSE, 1 = TRUE
    false-volume: uint,
    true-volume: uint,
    is-finalized: bool,
    tag: (string-ascii 64)
  }
)

(define-map trader-records
  { listing-id: uint, trader: principal, side: uint }
  { volume: uint }
)

(define-map earnings-withdrawn
  { listing-id: uint, trader: principal }
  { withdrawn: bool }
)

;; Private Functions
(define-private (compute-earnings (listing-id uint) (trader principal) (winning-side uint))
  (let (
    (listing-data (unwrap! (map-get? listings { listing-id: listing-id }) u0))
    (trader-volume (default-to u0 (get volume (map-get? trader-records { listing-id: listing-id, trader: trader, side: winning-side }))))
    (winning-pool (if (is-eq winning-side u1) (get true-volume listing-data) (get false-volume listing-data)))
    (total-pool (+ (get true-volume listing-data) (get false-volume listing-data)))
  )
    (if (is-eq trader-volume u0)
      u0
      (/ (* trader-volume total-pool) winning-pool)
    )
  )
)

;; Public Functions

;; Create a new prediction listing
(define-public (create-listing (question (string-ascii 256)) (details (string-ascii 1024)) (close-block uint) (tag (string-ascii 64)))
  (let (
    (listing-id (+ (var-get listing-counter) u1))
  )
    (asserts! (> close-block stacks-block-height) ERR_TRADING_CLOSED)
    (map-set listings
      { listing-id: listing-id }
      {
        question: question,
        details: details,
        merchant: tx-sender,
        close-block: close-block,
        settle-block: u0,
        result: none,
        false-volume: u0,
        true-volume: u0,
        is-finalized: false,
        tag: tag
      }
    )
    (var-set listing-counter listing-id)
    (ok listing-id)
  )
)

;; Place a trade on a listing
(define-public (place-trade (listing-id uint) (side uint) (volume uint))
  (let (
    (listing-data (unwrap! (map-get? listings { listing-id: listing-id }) ERR_LISTING_NOT_FOUND))
    (existing-volume (default-to u0 (get volume (map-get? trader-records { listing-id: listing-id, trader: tx-sender, side: side }))))
  )
    (asserts! (< stacks-block-height (get close-block listing-data)) ERR_TRADING_CLOSED)
    (asserts! (not (get is-finalized listing-data)) ERR_LISTING_FINALIZED)
    (asserts! (or (is-eq side u0) (is-eq side u1)) ERR_INVALID_SIDE)
    (asserts! (> volume u0) ERR_BALANCE_TOO_LOW)
    
    ;; Transfer STX from trader
    (try! (stx-transfer? volume tx-sender (as-contract tx-sender)))
    
    ;; Update trader record
    (map-set trader-records
      { listing-id: listing-id, trader: tx-sender, side: side }
      { volume: (+ existing-volume volume) }
    )
    
    ;; Update listing volumes
    (if (is-eq side u1)
      (map-set listings
        { listing-id: listing-id }
        (merge listing-data { true-volume: (+ (get true-volume listing-data) volume) })
      )
      (map-set listings
        { listing-id: listing-id }
        (merge listing-data { false-volume: (+ (get false-volume listing-data) volume) })
      )
    )
    
    (ok true)
  )
)

;; Finalize a listing (only merchant can finalize)
(define-public (finalize-listing (listing-id uint) (final-result uint))
  (let (
    (listing-data (unwrap! (map-get? listings { listing-id: listing-id }) ERR_LISTING_NOT_FOUND))
  )
    (asserts! (is-eq tx-sender (get merchant listing-data)) ERR_ACCESS_DENIED)
    (asserts! (>= stacks-block-height (get close-block listing-data)) ERR_TRADING_ACTIVE)
    (asserts! (not (get is-finalized listing-data)) ERR_LISTING_FINALIZED)
    (asserts! (or (is-eq final-result u0) (is-eq final-result u1)) ERR_INVALID_SIDE)
    
    (map-set listings
      { listing-id: listing-id }
      (merge listing-data {
        result: (some final-result),
        is-finalized: true,
        settle-block: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Withdraw earnings from a finalized listing
(define-public (withdraw-earnings (listing-id uint))
  (let (
    (listing-data (unwrap! (map-get? listings { listing-id: listing-id }) ERR_LISTING_NOT_FOUND))
    (final-result (unwrap! (get result listing-data) ERR_LISTING_NOT_FOUND))
    (already-withdrawn (default-to false (get withdrawn (map-get? earnings-withdrawn { listing-id: listing-id, trader: tx-sender }))))
    (trader-volume (default-to u0 (get volume (map-get? trader-records { listing-id: listing-id, trader: tx-sender, side: final-result }))))
    (total-earnings (compute-earnings listing-id tx-sender final-result))
    (commission-amount (/ (* total-earnings (var-get commission-rate)) u10000))
    (trader-earnings (- total-earnings commission-amount))
  )
    (asserts! (get is-finalized listing-data) ERR_LISTING_NOT_FOUND)
    (asserts! (not already-withdrawn) ERR_ACCESS_DENIED)
    (asserts! (> trader-volume u0) ERR_NO_TRADE_RECORD)
    
    ;; Mark as withdrawn
    (map-set earnings-withdrawn
      { listing-id: listing-id, trader: tx-sender }
      { withdrawn: true }
    )
    
    ;; Transfer earnings to trader
    (try! (as-contract (stx-transfer? trader-earnings tx-sender tx-sender)))
    
    ;; Transfer commission to protocol owner
    (try! (as-contract (stx-transfer? commission-amount tx-sender PROTOCOL_OWNER)))
    
    (ok trader-earnings)
  )
)

;; Read-only functions

;; Get listing information
(define-read-only (get-listing-info (listing-id uint))
  (map-get? listings { listing-id: listing-id })
)

;; Get trader record for a listing
(define-read-only (get-trader-record (listing-id uint) (trader principal) (side uint))
  (map-get? trader-records { listing-id: listing-id, trader: trader, side: side })
)

;; Get current listing prices (returns basis points)
(define-read-only (get-listing-prices (listing-id uint))
  (let (
    (listing-data (unwrap! (map-get? listings { listing-id: listing-id }) none))
    (true-volume (get true-volume listing-data))
    (false-volume (get false-volume listing-data))
    (total-volume (+ true-volume false-volume))
  )
    (if (is-eq total-volume u0)
      (some { true-price: u5000, false-price: u5000 }) ;; 50/50 if no volume
      (some {
        true-price: (/ (* true-volume u10000) total-volume),
        false-price: (/ (* false-volume u10000) total-volume)
      })
    )
  )
)

;; Get total listing count
(define-read-only (get-listing-count)
  (var-get listing-counter)
)

;; Check if trader has withdrawn earnings
(define-read-only (has-withdrawn-earnings (listing-id uint) (trader principal))
  (default-to false (get withdrawn (map-get? earnings-withdrawn { listing-id: listing-id, trader: trader })))
)

;; Calculate potential earnings for a trader
(define-read-only (get-potential-earnings (listing-id uint) (trader principal))
  (let (
    (listing-data (unwrap! (map-get? listings { listing-id: listing-id }) none))
  )
    (if (get is-finalized listing-data)
      (match (get result listing-data)
        final-result (some (compute-earnings listing-id trader final-result))
        none
      )
      none
    )
  )
)