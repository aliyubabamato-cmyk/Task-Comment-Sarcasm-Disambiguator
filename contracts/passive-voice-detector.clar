;; Passive Voice Detector
;; Identifies passive voice constructions and ownership-optional language
;; Highlights phrases like "mistakes were made" as potentially evasive

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-phrase (err u201))
(define-constant err-phrase-not-found (err u202))
(define-constant err-invalid-score (err u203))
(define-constant err-duplicate-phrase (err u204))
(define-constant err-analysis-not-found (err u205))

;; Data Variables
(define-data-var phrase-counter uint u0)
(define-data-var analysis-counter uint u0)
(define-data-var detection-threshold uint u60)
(define-data-var total-detections uint u0)

;; Data Maps
;; Store passive voice patterns and their accountability scores
(define-map passive-phrases
  { phrase-id: uint }
  {
    phrase-hash: (buff 32),
    evasion-score: uint,
    category: (string-ascii 30),
    detected-count: uint,
    last-detected: uint
  }
)

;; Store phrase analysis results
(define-map phrase-analyses
  { analysis-id: uint }
  {
    submitter: principal,
    phrase-id: uint,
    context-hash: (buff 32),
    ownership-clarity: uint,
    passive-confidence: uint,
    timestamp: uint,
    is-evasive: bool
  }
)

;; Store accountability indicators
(define-map accountability-markers
  { marker-id: uint }
  {
    indicator-type: (string-ascii 40),
    accountability-score: uint,
    weight: uint,
    usage-frequency: uint
  }
)

;; Store user detection statistics
(define-map user-detection-stats
  { user: principal }
  {
    total-submissions: uint,
    passive-detected: uint,
    accuracy-score: uint,
    last-submission: uint
  }
)

;; Store linguistic pattern categories
(define-map pattern-categories
  { category-id: uint }
  {
    category-name: (string-ascii 30),
    severity-level: uint,
    total-patterns: uint,
    detection-rate: uint
  }
)

;; Private Functions

;; Calculate ownership clarity based on multiple factors
(define-private (calculate-ownership-clarity (evasion-score uint) (confidence uint))
  (let
    (
      (base-clarity (- u100 evasion-score))
      (adjusted-clarity (/ (* base-clarity confidence) u100))
    )
    adjusted-clarity
  )
)

;; Determine if phrase is evasive based on threshold
(define-private (is-evasive-language (evasion-score uint))
  (>= evasion-score (var-get detection-threshold))
)

;; Calculate detection confidence
(define-private (calculate-detection-confidence (phrase-score uint) (historical-accuracy uint))
  (let
    (
      (base-confidence phrase-score)
      (adjusted (/ (+ base-confidence historical-accuracy) u2))
    )
    (if (> adjusted u100) u100 adjusted)
  )
)

;; Normalize score to valid range
(define-private (normalize-to-hundred (value uint))
  (if (> value u100) u100 value)
)

;; Public Functions

;; Register a passive voice phrase
(define-public (register-passive-phrase (phrase-hash (buff 32)) (evasion-score uint) (category (string-ascii 30)))
  (let
    (
      (phrase-id (+ (var-get phrase-counter) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= evasion-score u100) err-invalid-score)
    (map-set passive-phrases
      { phrase-id: phrase-id }
      {
        phrase-hash: phrase-hash,
        evasion-score: evasion-score,
        category: category,
        detected-count: u0,
        last-detected: u0
      }
    )
    (var-set phrase-counter phrase-id)
    (ok phrase-id)
  )
)

;; Analyze text for passive voice
(define-public (analyze-phrase (phrase-id uint) (context-hash (buff 32)))
  (let
    (
      (phrase-data (unwrap! (map-get? passive-phrases { phrase-id: phrase-id }) err-phrase-not-found))
      (analysis-id (+ (var-get analysis-counter) u1))
      (evasion-score (get evasion-score phrase-data))
      (user-stats (default-to 
        { total-submissions: u0, passive-detected: u0, accuracy-score: u50, last-submission: u0 }
        (map-get? user-detection-stats { user: tx-sender })
      ))
      (confidence (calculate-detection-confidence evasion-score (get accuracy-score user-stats)))
      (ownership (calculate-ownership-clarity evasion-score confidence))
      (is-evasive (is-evasive-language evasion-score))
    )
    (map-set phrase-analyses
      { analysis-id: analysis-id }
      {
        submitter: tx-sender,
        phrase-id: phrase-id,
        context-hash: context-hash,
        ownership-clarity: ownership,
        passive-confidence: confidence,
        timestamp: stacks-block-height,
        is-evasive: is-evasive
      }
    )
    (increment-phrase-detection phrase-id)
    (update-user-stats tx-sender is-evasive)
    (var-set analysis-counter analysis-id)
    (if is-evasive
      (var-set total-detections (+ (var-get total-detections) u1))
      true
    )
    (ok analysis-id)
  )
)

;; Register accountability marker
(define-public (register-accountability-marker (marker-id uint) (indicator-type (string-ascii 40)) (score uint) (weight uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= score u100) err-invalid-score)
    (asserts! (<= weight u100) err-invalid-score)
    (ok (map-set accountability-markers
      { marker-id: marker-id }
      {
        indicator-type: indicator-type,
        accountability-score: score,
        weight: weight,
        usage-frequency: u0
      }
    ))
  )
)

;; Update evasion score for a phrase
(define-public (update-evasion-score (phrase-id uint) (new-score uint))
  (let
    (
      (phrase-data (unwrap! (map-get? passive-phrases { phrase-id: phrase-id }) err-phrase-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-score u100) err-invalid-score)
    (ok (map-set passive-phrases
      { phrase-id: phrase-id }
      (merge phrase-data { evasion-score: new-score })
    ))
  )
)

;; Register a pattern category
(define-public (register-pattern-category (category-id uint) (name (string-ascii 30)) (severity uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= severity u10) err-invalid-score)
    (ok (map-set pattern-categories
      { category-id: category-id }
      {
        category-name: name,
        severity-level: severity,
        total-patterns: u0,
        detection-rate: u0
      }
    ))
  )
)

;; Update detection threshold
(define-public (set-detection-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (>= new-threshold u0) (<= new-threshold u100)) err-invalid-score)
    (ok (var-set detection-threshold new-threshold))
  )
)

;; Read-only Functions

;; Get passive phrase data
(define-read-only (get-passive-phrase (phrase-id uint))
  (map-get? passive-phrases { phrase-id: phrase-id })
)

;; Get analysis results
(define-read-only (get-analysis (analysis-id uint))
  (map-get? phrase-analyses { analysis-id: analysis-id })
)

;; Get accountability marker
(define-read-only (get-accountability-marker (marker-id uint))
  (map-get? accountability-markers { marker-id: marker-id })
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (map-get? user-detection-stats { user: user })
)

;; Get pattern category
(define-read-only (get-pattern-category (category-id uint))
  (map-get? pattern-categories { category-id: category-id })
)

;; Get current detection threshold
(define-read-only (get-detection-threshold)
  (ok (var-get detection-threshold))
)

;; Get total detections
(define-read-only (get-total-detections)
  (ok (var-get total-detections))
)

;; Get phrase counter
(define-read-only (get-phrase-count)
  (ok (var-get phrase-counter))
)

;; Helper Functions

;; Increment phrase detection count
(define-private (increment-phrase-detection (phrase-id uint))
  (match (map-get? passive-phrases { phrase-id: phrase-id })
    phrase-data
      (map-set passive-phrases
        { phrase-id: phrase-id }
        (merge phrase-data 
          { 
            detected-count: (+ (get detected-count phrase-data) u1),
            last-detected: stacks-block-height
          }
        )
      )
    false
  )
)

;; Update user detection statistics
(define-private (update-user-stats (user principal) (detected-passive bool))
  (match (map-get? user-detection-stats { user: user })
    user-data
      (let
        (
          (new-total (+ (get total-submissions user-data) u1))
          (new-detected (if detected-passive (+ (get passive-detected user-data) u1) (get passive-detected user-data)))
          (new-accuracy (/ (* new-detected u100) new-total))
        )
        (map-set user-detection-stats
          { user: user }
          {
            total-submissions: new-total,
            passive-detected: new-detected,
            accuracy-score: new-accuracy,
            last-submission: stacks-block-height
          }
        )
      )
    (map-set user-detection-stats
      { user: user }
      {
        total-submissions: u1,
        passive-detected: (if detected-passive u1 u0),
        accuracy-score: (if detected-passive u100 u0),
        last-submission: stacks-block-height
      }
    )
  )
)

