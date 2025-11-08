;; Tone to Action Mapper
;; Maps detected sarcasm or ambiguous tone to specific, non-snarky actionable steps
;; Converts unclear feedback into constructive guidance

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u300))
(define-constant err-invalid-tone (err u301))
(define-constant err-mapping-not-found (err u302))
(define-constant err-invalid-action (err u303))
(define-constant err-duplicate-mapping (err u304))
(define-constant err-conversion-failed (err u305))

;; Data Variables
(define-data-var mapping-counter uint u0)
(define-data-var conversion-counter uint u0)
(define-data-var total-conversions uint u0)
(define-data-var neutralization-threshold uint u70)

;; Data Maps
;; Store tone type definitions and their characteristics
(define-map tone-types
  { tone-id: uint }
  {
    tone-name: (string-ascii 40),
    negativity-score: uint,
    ambiguity-level: uint,
    requires-clarification: bool,
    priority-level: uint
  }
)

;; Store action mappings for different tones
(define-map tone-action-mappings
  { mapping-id: uint }
  {
    tone-id: uint,
    original-sentiment: int,
    action-category: (string-ascii 50),
    neutralized-sentiment: int,
    usage-count: uint
  }
)

;; Store conversion results
(define-map tone-conversions
  { conversion-id: uint }
  {
    converter: principal,
    input-tone-id: uint,
    output-action-id: uint,
    context-hash: (buff 32),
    neutralization-score: uint,
    timestamp: uint,
    was-successful: bool
  }
)

;; Store actionable steps database
(define-map actionable-steps
  { action-id: uint }
  {
    action-description: (string-ascii 100),
    constructiveness-score: uint,
    applicable-tones: (list 5 uint),
    effectiveness-rating: uint,
    times-applied: uint
  }
)

;; Store user conversion statistics
(define-map user-conversion-stats
  { user: principal }
  {
    total-conversions: uint,
    successful-conversions: uint,
    average-neutralization: uint,
    last-conversion: uint
  }
)

;; Store feedback improvement metrics
(define-map improvement-metrics
  { metric-id: uint }
  {
    before-score: uint,
    after-score: uint,
    improvement-percentage: uint,
    conversion-id: uint
  }
)

;; Private Functions

;; Calculate neutralization effectiveness
(define-private (calculate-neutralization (original int) (neutralized int))
  (let
    (
      (difference (if (> original neutralized)
        (- original neutralized)
        (- neutralized original)
      ))
      (percentage (/ (* (to-uint difference) u100) u100))
    )
    (if (> percentage u100) u100 percentage)
  )
)

;; Determine if tone needs neutralization
(define-private (needs-neutralization (negativity uint))
  (>= negativity (var-get neutralization-threshold))
)

;; Calculate action applicability score
(define-private (calculate-applicability (tone-negativity uint) (action-constructiveness uint))
  (let
    (
      (balance (/ (+ (- u100 tone-negativity) action-constructiveness) u2))
    )
    balance
  )
)

;; Validate sentiment range
(define-private (is-valid-sentiment (sentiment int))
  (and (>= sentiment -100) (<= sentiment 100))
)

;; Public Functions

;; Register a tone type
(define-public (register-tone-type (tone-id uint) (name (string-ascii 40)) (negativity uint) (ambiguity uint) (needs-clarification bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= negativity u100) err-invalid-tone)
    (asserts! (<= ambiguity u100) err-invalid-tone)
    (asserts! (is-none (map-get? tone-types { tone-id: tone-id })) err-duplicate-mapping)
    (ok (map-set tone-types
      { tone-id: tone-id }
      {
        tone-name: name,
        negativity-score: negativity,
        ambiguity-level: ambiguity,
        requires-clarification: needs-clarification,
        priority-level: (/ (+ negativity ambiguity) u2)
      }
    ))
  )
)

;; Create tone to action mapping
(define-public (create-mapping (tone-id uint) (original-sentiment int) (category (string-ascii 50)) (neutralized-sentiment int))
  (let
    (
      (mapping-id (+ (var-get mapping-counter) u1))
      (tone-data (unwrap! (map-get? tone-types { tone-id: tone-id }) err-invalid-tone))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-valid-sentiment original-sentiment) err-invalid-action)
    (asserts! (is-valid-sentiment neutralized-sentiment) err-invalid-action)
    (map-set tone-action-mappings
      { mapping-id: mapping-id }
      {
        tone-id: tone-id,
        original-sentiment: original-sentiment,
        action-category: category,
        neutralized-sentiment: neutralized-sentiment,
        usage-count: u0
      }
    )
    (var-set mapping-counter mapping-id)
    (ok mapping-id)
  )
)

;; Convert tone to actionable step
(define-public (convert-tone-to-action (tone-id uint) (action-id uint) (context-hash (buff 32)))
  (let
    (
      (tone-data (unwrap! (map-get? tone-types { tone-id: tone-id }) err-invalid-tone))
      (action-data (unwrap! (map-get? actionable-steps { action-id: action-id }) err-invalid-action))
      (conversion-id (+ (var-get conversion-counter) u1))
      (negativity (get negativity-score tone-data))
      (constructiveness (get constructiveness-score action-data))
      (neutralization (calculate-applicability negativity constructiveness))
      (is-successful (>= neutralization u60))
    )
    (map-set tone-conversions
      { conversion-id: conversion-id }
      {
        converter: tx-sender,
        input-tone-id: tone-id,
        output-action-id: action-id,
        context-hash: context-hash,
        neutralization-score: neutralization,
        timestamp: stacks-block-height,
        was-successful: is-successful
      }
    )
    (increment-mapping-usage tone-id)
    (increment-action-usage action-id)
    (update-user-conversion-stats tx-sender is-successful neutralization)
    (var-set conversion-counter conversion-id)
    (var-set total-conversions (+ (var-get total-conversions) u1))
    (ok conversion-id)
  )
)

;; Register actionable step
(define-public (register-actionable-step (action-id uint) (description (string-ascii 100)) (constructiveness uint) (applicable-tones (list 5 uint)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= constructiveness u100) err-invalid-action)
    (asserts! (is-none (map-get? actionable-steps { action-id: action-id })) err-duplicate-mapping)
    (ok (map-set actionable-steps
      { action-id: action-id }
      {
        action-description: description,
        constructiveness-score: constructiveness,
        applicable-tones: applicable-tones,
        effectiveness-rating: u50,
        times-applied: u0
      }
    ))
  )
)

;; Update action effectiveness rating
(define-public (update-effectiveness (action-id uint) (new-rating uint))
  (let
    (
      (action-data (unwrap! (map-get? actionable-steps { action-id: action-id }) err-invalid-action))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-rating u100) err-invalid-action)
    (ok (map-set actionable-steps
      { action-id: action-id }
      (merge action-data { effectiveness-rating: new-rating })
    ))
  )
)

;; Record improvement metric
(define-public (record-improvement (metric-id uint) (before uint) (after uint) (conversion-id uint))
  (let
    (
      (improvement (if (> after before) (- after before) u0))
      (percentage (if (> before u0) (/ (* improvement u100) before) u0))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set improvement-metrics
      { metric-id: metric-id }
      {
        before-score: before,
        after-score: after,
        improvement-percentage: percentage,
        conversion-id: conversion-id
      }
    ))
  )
)

;; Read-only Functions

;; Get tone type data
(define-read-only (get-tone-type (tone-id uint))
  (map-get? tone-types { tone-id: tone-id })
)

;; Get action mapping
(define-read-only (get-mapping (mapping-id uint))
  (map-get? tone-action-mappings { mapping-id: mapping-id })
)

;; Get conversion result
(define-read-only (get-conversion (conversion-id uint))
  (map-get? tone-conversions { conversion-id: conversion-id })
)

;; Get actionable step
(define-read-only (get-actionable-step (action-id uint))
  (map-get? actionable-steps { action-id: action-id })
)

;; Get user conversion statistics
(define-read-only (get-user-conversion-stats (user principal))
  (map-get? user-conversion-stats { user: user })
)

;; Get improvement metric
(define-read-only (get-improvement-metric (metric-id uint))
  (map-get? improvement-metrics { metric-id: metric-id })
)

;; Get total conversions
(define-read-only (get-total-conversions)
  (ok (var-get total-conversions))
)

;; Get neutralization threshold
(define-read-only (get-neutralization-threshold)
  (ok (var-get neutralization-threshold))
)

;; Helper Functions

;; Increment mapping usage count
(define-private (increment-mapping-usage (tone-id uint))
  (let
    (
      (current-mappings (filter-mappings-by-tone tone-id))
    )
    true
  )
)

;; Filter helper for tone mappings
(define-private (filter-mappings-by-tone (tone-id uint))
  tone-id
)

;; Increment action usage count
(define-private (increment-action-usage (action-id uint))
  (match (map-get? actionable-steps { action-id: action-id })
    action-data
      (map-set actionable-steps
        { action-id: action-id }
        (merge action-data { times-applied: (+ (get times-applied action-data) u1) })
      )
    false
  )
)

;; Update user conversion statistics
(define-private (update-user-conversion-stats (user principal) (successful bool) (neutralization-score uint))
  (match (map-get? user-conversion-stats { user: user })
    user-data
      (let
        (
          (new-total (+ (get total-conversions user-data) u1))
          (new-successful (if successful (+ (get successful-conversions user-data) u1) (get successful-conversions user-data)))
          (current-avg (get average-neutralization user-data))
          (new-avg (/ (+ (* current-avg (get total-conversions user-data)) neutralization-score) new-total))
        )
        (map-set user-conversion-stats
          { user: user }
          {
            total-conversions: new-total,
            successful-conversions: new-successful,
            average-neutralization: new-avg,
            last-conversion: stacks-block-height
          }
        )
      )
    (map-set user-conversion-stats
      { user: user }
      {
        total-conversions: u1,
        successful-conversions: (if successful u1 u0),
        average-neutralization: neutralization-score,
        last-conversion: stacks-block-height
      }
    )
  )
)

;; title: tone-to-action-mapper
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

