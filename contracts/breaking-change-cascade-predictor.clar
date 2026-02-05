;; title: breaking-change-cascade-predictor
;; version: 1.0.0
;; summary: Forecasts which minor version bump will brick your entire build pipeline at 3 AM
;; description: This contract analyzes version changes and predicts breaking change cascades
;;              to help developers avoid catastrophic build failures through predictive analytics.

;; ============================================
;; Constants
;; ============================================

(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u200))
(define-constant ERR_INVALID_PACKAGE (err u201))
(define-constant ERR_INVALID_VERSION (err u202))
(define-constant ERR_INVALID_RISK_LEVEL (err u203))
(define-constant ERR_PACKAGE_NOT_FOUND (err u204))
(define-constant ERR_VERSION_NOT_FOUND (err u205))
(define-constant ERR_INVALID_SEVERITY (err u206))

;; Risk level constants (0-10 scale)
(define-constant RISK_MINIMAL u0)
(define-constant RISK_LOW u2)
(define-constant RISK_MEDIUM u5)
(define-constant RISK_HIGH u7)
(define-constant RISK_CRITICAL u10)

;; Severity thresholds
(define-constant SEVERITY_THRESHOLD_WARNING u3)
(define-constant SEVERITY_THRESHOLD_DANGER u7)
(define-constant MAX_VERSION_LENGTH u20)
(define-constant MAX_RISK_SCORE u1000)

;; ============================================
;; Data Variables
;; ============================================

(define-data-var total-version-changes uint u0)
(define-data-var total-breaking-changes uint u0)
(define-data-var total-build-failures-predicted uint u0)
(define-data-var contract-administrator principal CONTRACT_OWNER)
(define-data-var prediction-enabled bool true)
(define-data-var global-risk-multiplier uint u100) ;; Percentage (100 = 1.0x)

;; ============================================
;; Data Maps
;; ============================================

;; Version change records
(define-map version-changes
  { package-name: (string-ascii 100), change-id: uint }
  {
    from-version: (string-ascii 20),
    to-version: (string-ascii 20),
    risk-level: uint,
    is-breaking: bool,
    cascade-impact: uint,
    recorded-at: uint,
    reported-by: principal,
    confirmed-failures: uint
  }
)

;; Package risk profiles
(define-map package-risk-profiles
  { package-name: (string-ascii 100) }
  {
    total-changes: uint,
    breaking-changes: uint,
    avg-risk-score: uint,
    last-breaking-version: (string-ascii 20),
    danger-rating: uint,
    last-updated: uint
  }
)

;; Cascade predictions
(define-map cascade-predictions
  { package-name: (string-ascii 100), version: (string-ascii 20) }
  {
    predicted-failures: uint,
    affected-packages: uint,
    confidence-score: uint,
    severity-level: uint,
    prediction-timestamp: uint
  }
)

;; Build failure reports
(define-map build-failures
  { reporter: principal, timestamp: uint }
  {
    package-name: (string-ascii 100),
    version: (string-ascii 20),
    failure-type: (string-ascii 50),
    cascade-detected: bool
  }
)

;; Alert system
(define-map package-alerts
  { package-name: (string-ascii 100) }
  {
    alert-level: uint,
    alert-count: uint,
    last-alert: uint,
    auto-warnings-enabled: bool
  }
)

;; Package change counter for unique IDs
(define-map package-change-counter
  { package-name: (string-ascii 100) }
  { counter: uint }
)

;; ============================================
;; Private Functions
;; ============================================

;; Calculate risk score based on multiple factors
(define-private (calculate-risk-score (risk-level uint) (cascade-impact uint) (breaking bool))
  (let
    (
      (base-score (* risk-level u10))
      (cascade-factor (* cascade-impact u5))
      (breaking-bonus (if breaking u50 u0))
      (total-score (+ base-score cascade-factor breaking-bonus))
    )
    (if (> total-score MAX_RISK_SCORE)
      MAX_RISK_SCORE
      total-score
    )
  )
)

;; Validate version string
(define-private (is-valid-version (version (string-ascii 20)))
  (and
    (> (len version) u0)
    (<= (len version) MAX_VERSION_LENGTH)
  )
)

;; Validate package name
(define-private (is-valid-package-name (name (string-ascii 100)))
  (and
    (> (len name) u0)
    (<= (len name) u100)
  )
)

;; Determine severity level from risk score
(define-private (get-severity-level (risk-score uint))
  (if (>= risk-score u700)
    RISK_CRITICAL
    (if (>= risk-score u500)
      RISK_HIGH
      (if (>= risk-score u300)
        RISK_MEDIUM
        RISK_LOW
      )
    )
  )
)

;; Update package risk profile
(define-private (update-risk-profile (package-name (string-ascii 100)) (is-breaking bool) (risk-level uint) (version (string-ascii 20)))
  (let
    (
      (current-profile (default-to
        { total-changes: u0, breaking-changes: u0, avg-risk-score: u0, last-breaking-version: "", danger-rating: u0, last-updated: u0 }
        (map-get? package-risk-profiles { package-name: package-name })
      ))
      (new-total-changes (+ (get total-changes current-profile) u1))
      (new-breaking-count (if is-breaking (+ (get breaking-changes current-profile) u1) (get breaking-changes current-profile)))
      (new-avg-risk (/ (+ (get avg-risk-score current-profile) risk-level) u2))
      (new-danger (if (> new-breaking-count u5) (+ (get danger-rating current-profile) u10) (get danger-rating current-profile)))
    )
    (map-set package-risk-profiles
      { package-name: package-name }
      {
        total-changes: new-total-changes,
        breaking-changes: new-breaking-count,
        avg-risk-score: new-avg-risk,
        last-breaking-version: (if is-breaking version (get last-breaking-version current-profile)),
        danger-rating: new-danger,
        last-updated: burn-block-height
      }
    )
  )
)

;; Get next change ID for a package
(define-private (get-next-change-id (package-name (string-ascii 100)))
  (let
    (
      (current-counter (default-to { counter: u0 } (map-get? package-change-counter { package-name: package-name })))
      (next-id (+ (get counter current-counter) u1))
    )
    (map-set package-change-counter { package-name: package-name } { counter: next-id })
    next-id
  )
)

;; Trigger alert if risk is high
(define-private (check-and-trigger-alert (package-name (string-ascii 100)) (severity uint))
  (if (>= severity SEVERITY_THRESHOLD_WARNING)
    (let
      (
        (current-alert (default-to
          { alert-level: u0, alert-count: u0, last-alert: u0, auto-warnings-enabled: true }
          (map-get? package-alerts { package-name: package-name })
        ))
      )
      (map-set package-alerts
        { package-name: package-name }
        {
          alert-level: severity,
          alert-count: (+ (get alert-count current-alert) u1),
          last-alert: burn-block-height,
          auto-warnings-enabled: (get auto-warnings-enabled current-alert)
        }
      )
    )
    true
  )
)

;; ============================================
;; Public Functions
;; ============================================

;; Log a version change with risk assessment
(define-public (log-version-change (package-name (string-ascii 100)) (from-version (string-ascii 20)) (to-version (string-ascii 20)) (risk-level uint) (cascade-impact uint) (is-breaking bool))
  (let
    (
      (change-id (get-next-change-id package-name))
      (risk-score (calculate-risk-score risk-level cascade-impact is-breaking))
      (severity (get-severity-level risk-score))
    )
    (asserts! (var-get prediction-enabled) ERR_UNAUTHORIZED)
    (asserts! (is-valid-package-name package-name) ERR_INVALID_PACKAGE)
    (asserts! (is-valid-version from-version) ERR_INVALID_VERSION)
    (asserts! (is-valid-version to-version) ERR_INVALID_VERSION)
    (asserts! (<= risk-level u10) ERR_INVALID_RISK_LEVEL)
    
    ;; Record version change
    (map-set version-changes
      { package-name: package-name, change-id: change-id }
      {
        from-version: from-version,
        to-version: to-version,
        risk-level: risk-level,
        is-breaking: is-breaking,
        cascade-impact: cascade-impact,
        recorded-at: burn-block-height,
        reported-by: tx-sender,
        confirmed-failures: u0
      }
    )
    
    ;; Update statistics
    (var-set total-version-changes (+ (var-get total-version-changes) u1))
    (if is-breaking
      (var-set total-breaking-changes (+ (var-get total-breaking-changes) u1))
      true
    )
    
    ;; Update risk profile
    (update-risk-profile package-name is-breaking risk-level to-version)
    
    ;; Check and trigger alerts
    (check-and-trigger-alert package-name severity)
    
    (ok { change-id: change-id, risk-score: risk-score, severity: severity })
  )
)

;; Create cascade prediction
(define-public (predict-cascade (package-name (string-ascii 100)) (version (string-ascii 20)) (predicted-failures uint) (affected-packages uint) (confidence-score uint))
  (let
    (
      (severity (if (> predicted-failures u10) RISK_CRITICAL (if (> predicted-failures u5) RISK_HIGH RISK_MEDIUM)))
    )
    (asserts! (is-valid-package-name package-name) ERR_INVALID_PACKAGE)
    (asserts! (is-valid-version version) ERR_INVALID_VERSION)
    (asserts! (<= confidence-score u100) ERR_INVALID_SEVERITY)
    
    (map-set cascade-predictions
      { package-name: package-name, version: version }
      {
        predicted-failures: predicted-failures,
        affected-packages: affected-packages,
        confidence-score: confidence-score,
        severity-level: severity,
        prediction-timestamp: burn-block-height
      }
    )
    
    (var-set total-build-failures-predicted (+ (var-get total-build-failures-predicted) predicted-failures))
    
    (ok severity)
  )
)

;; Report actual build failure
(define-public (report-build-failure (package-name (string-ascii 100)) (version (string-ascii 20)) (failure-type (string-ascii 50)) (cascade-detected bool))
  (begin
    (asserts! (is-valid-package-name package-name) ERR_INVALID_PACKAGE)
    (asserts! (is-valid-version version) ERR_INVALID_VERSION)
    
    (map-set build-failures
      { reporter: tx-sender, timestamp: burn-block-height }
      {
        package-name: package-name,
        version: version,
        failure-type: failure-type,
        cascade-detected: cascade-detected
      }
    )
    
    (ok true)
  )
)

;; Confirm breaking change increased failure count
(define-public (confirm-failure (package-name (string-ascii 100)) (change-id uint))
  (let
    (
      (change-record (map-get? version-changes { package-name: package-name, change-id: change-id }))
    )
    (asserts! (is-some change-record) ERR_VERSION_NOT_FOUND)
    
    (map-set version-changes
      { package-name: package-name, change-id: change-id }
      (merge (unwrap-panic change-record)
        { confirmed-failures: (+ (get confirmed-failures (unwrap-panic change-record)) u1) }
      )
    )
    
    (ok true)
  )
)

;; Toggle prediction system
(define-public (set-prediction-enabled (enabled bool))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-administrator)) ERR_UNAUTHORIZED)
    (var-set prediction-enabled enabled)
    (ok enabled)
  )
)

;; Update global risk multiplier
(define-public (set-risk-multiplier (multiplier uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-administrator)) ERR_UNAUTHORIZED)
    (asserts! (<= multiplier u200) ERR_INVALID_RISK_LEVEL)
    (var-set global-risk-multiplier multiplier)
    (ok multiplier)
  )
)

;; Transfer admin rights
(define-public (transfer-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-administrator)) ERR_UNAUTHORIZED)
    (var-set contract-administrator new-admin)
    (ok new-admin)
  )
)

;; ============================================
;; Read-Only Functions
;; ============================================

;; Get version change details
(define-read-only (get-version-change (package-name (string-ascii 100)) (change-id uint))
  (match (map-get? version-changes { package-name: package-name, change-id: change-id })
    change (ok change)
    ERR_VERSION_NOT_FOUND
  )
)

;; Get package risk profile
(define-read-only (get-risk-profile (package-name (string-ascii 100)))
  (match (map-get? package-risk-profiles { package-name: package-name })
    profile (ok profile)
    ERR_PACKAGE_NOT_FOUND
  )
)

;; Get cascade prediction
(define-read-only (get-cascade-prediction (package-name (string-ascii 100)) (version (string-ascii 20)))
  (match (map-get? cascade-predictions { package-name: package-name, version: version })
    prediction (ok prediction)
    ERR_VERSION_NOT_FOUND
  )
)

;; Get package alert status
(define-read-only (get-alert-status (package-name (string-ascii 100)))
  (match (map-get? package-alerts { package-name: package-name })
    alert (ok alert)
    (ok { alert-level: u0, alert-count: u0, last-alert: u0, auto-warnings-enabled: true })
  )
)

;; Get build failure report
(define-read-only (get-build-failure (reporter principal) (timestamp uint))
  (match (map-get? build-failures { reporter: reporter, timestamp: timestamp })
    failure (ok failure)
    ERR_VERSION_NOT_FOUND
  )
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-changes: (var-get total-version-changes),
    total-breaking: (var-get total-breaking-changes),
    predicted-failures: (var-get total-build-failures-predicted),
    prediction-enabled: (var-get prediction-enabled),
    risk-multiplier: (var-get global-risk-multiplier),
    administrator: (var-get contract-administrator)
  })
)

;; Calculate overall risk score for a package
(define-read-only (get-overall-risk-score (package-name (string-ascii 100)))
  (match (map-get? package-risk-profiles { package-name: package-name })
    profile (ok (* (get avg-risk-score profile) (var-get global-risk-multiplier) (/ u1 u100)))
    ERR_PACKAGE_NOT_FOUND
  )
)

;; Check if prediction is enabled
(define-read-only (is-prediction-enabled)
  (ok (var-get prediction-enabled))
)

;; Get current administrator
(define-read-only (get-administrator)
  (ok (var-get contract-administrator))
)
