;; title: transitive-dependency-explosion-coefficient
;; version: 1.0.0
;; summary: Measures how installing one package pulls in hundreds of others
;; description: This contract tracks package installations and calculates the transitive
;;              dependency explosion coefficient to help developers understand the true
;;              cost of adding dependencies to their projects.

;; ============================================
;; Constants
;; ============================================

(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_PACKAGE (err u101))
(define-constant ERR_INVALID_COUNT (err u102))
(define-constant ERR_PACKAGE_NOT_FOUND (err u103))
(define-constant ERR_ALREADY_EXISTS (err u104))
(define-constant ERR_INVALID_COEFFICIENT (err u105))

;; Maximum values for validation
(define-constant MAX_DEPENDENCY_COUNT u10000)
(define-constant MAX_PACKAGE_NAME_LENGTH u100)
(define-constant COEFFICIENT_MULTIPLIER u1000) ;; For decimal precision

;; ============================================
;; Data Variables
;; ============================================

(define-data-var total-packages-tracked uint u0)
(define-data-var total-dependencies-recorded uint u0)
(define-data-var contract-administrator principal CONTRACT_OWNER)
(define-data-var tracking-enabled bool true)

;; ============================================
;; Data Maps
;; ============================================

;; Main package tracking map
(define-map package-records
  { package-name: (string-ascii 100) }
  {
    direct-deps: uint,
    total-transitive-deps: uint,
    explosion-coefficient: uint,
    install-count: uint,
    first-recorded: uint,
    last-updated: uint,
    recorded-by: principal
  }
)

;; Historical tracking for trend analysis
(define-map package-history
  { package-name: (string-ascii 100), timestamp: uint }
  {
    transitive-count: uint,
    coefficient-snapshot: uint
  }
)

;; Developer sanity metrics
(define-map developer-metrics
  { developer: principal }
  {
    packages-installed: uint,
    total-deps-added: uint,
    sanity-score: uint,
    last-activity: uint
  }
)

;; Package popularity and impact
(define-map package-impact
  { package-name: (string-ascii 100) }
  {
    popularity-score: uint,
    avg-explosion: uint,
    community-reports: uint
  }
)

;; ============================================
;; Private Functions
;; ============================================

;; Calculate explosion coefficient (transitive / direct)
(define-private (calculate-coefficient (direct uint) (transitive uint))
  (if (is-eq direct u0)
    u0
    (/ (* transitive COEFFICIENT_MULTIPLIER) direct)
  )
)

;; Validate package name
(define-private (is-valid-package-name (name (string-ascii 100)))
  (and
    (> (len name) u0)
    (<= (len name) MAX_PACKAGE_NAME_LENGTH)
  )
)

;; Update developer metrics
(define-private (update-developer-metrics (dev principal) (deps-added uint))
  (let
    (
      (current-metrics (default-to
        { packages-installed: u0, total-deps-added: u0, sanity-score: u100, last-activity: u0 }
        (map-get? developer-metrics { developer: dev })
      ))
      (new-total-deps (+ (get total-deps-added current-metrics) deps-added))
      (new-sanity (if (> new-total-deps u1000)
        (- u100 (/ new-total-deps u10))
        u100
      ))
    )
    (map-set developer-metrics
      { developer: dev }
      {
        packages-installed: (+ (get packages-installed current-metrics) u1),
        total-deps-added: new-total-deps,
        sanity-score: new-sanity,
        last-activity: burn-block-height
      }
    )
  )
)

;; Calculate average explosion for impact metrics
(define-private (update-package-impact (package-name (string-ascii 100)) (coefficient uint))
  (let
    (
      (current-impact (default-to
        { popularity-score: u0, avg-explosion: u0, community-reports: u0 }
        (map-get? package-impact { package-name: package-name })
      ))
      (new-popularity (+ (get popularity-score current-impact) u1))
      (new-avg (/ (+ (get avg-explosion current-impact) coefficient) u2))
    )
    (map-set package-impact
      { package-name: package-name }
      {
        popularity-score: new-popularity,
        avg-explosion: new-avg,
        community-reports: (get community-reports current-impact)
      }
    )
  )
)

;; ============================================
;; Public Functions
;; ============================================

;; Record a new package installation
(define-public (record-installation (package-name (string-ascii 100)) (direct-deps uint) (transitive-deps uint))
  (let
    (
      (coefficient (calculate-coefficient direct-deps transitive-deps))
      (existing-record (map-get? package-records { package-name: package-name }))
    )
    (asserts! (var-get tracking-enabled) ERR_UNAUTHORIZED)
    (asserts! (is-valid-package-name package-name) ERR_INVALID_PACKAGE)
    (asserts! (<= transitive-deps MAX_DEPENDENCY_COUNT) ERR_INVALID_COUNT)
    
    ;; Update or create package record
    (if (is-none existing-record)
      (begin
        (map-set package-records
          { package-name: package-name }
          {
            direct-deps: direct-deps,
            total-transitive-deps: transitive-deps,
            explosion-coefficient: coefficient,
            install-count: u1,
            first-recorded: burn-block-height,
            last-updated: burn-block-height,
            recorded-by: tx-sender
          }
        )
        (var-set total-packages-tracked (+ (var-get total-packages-tracked) u1))
      )
      (map-set package-records
        { package-name: package-name }
        (merge (unwrap-panic existing-record)
          {
            install-count: (+ (get install-count (unwrap-panic existing-record)) u1),
            last-updated: burn-block-height
          }
        )
      )
    )
    
    ;; Record history snapshot
    (map-set package-history
      { package-name: package-name, timestamp: burn-block-height }
      {
        transitive-count: transitive-deps,
        coefficient-snapshot: coefficient
      }
    )
    
    ;; Update metrics
    (update-developer-metrics tx-sender transitive-deps)
    (update-package-impact package-name coefficient)
    (var-set total-dependencies-recorded (+ (var-get total-dependencies-recorded) transitive-deps))
    
    (ok coefficient)
  )
)

;; Report community feedback on a package
(define-public (report-package-issue (package-name (string-ascii 100)))
  (let
    (
      (current-impact (map-get? package-impact { package-name: package-name }))
    )
    (asserts! (is-some current-impact) ERR_PACKAGE_NOT_FOUND)
    
    (map-set package-impact
      { package-name: package-name }
      (merge (unwrap-panic current-impact)
        { community-reports: (+ (get community-reports (unwrap-panic current-impact)) u1) }
      )
    )
    (ok true)
  )
)

;; Toggle tracking (admin only)
(define-public (set-tracking-enabled (enabled bool))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-administrator)) ERR_UNAUTHORIZED)
    (var-set tracking-enabled enabled)
    (ok enabled)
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

;; Get package explosion coefficient
(define-read-only (get-explosion-coefficient (package-name (string-ascii 100)))
  (match (map-get? package-records { package-name: package-name })
    record (ok (get explosion-coefficient record))
    ERR_PACKAGE_NOT_FOUND
  )
)

;; Get complete package record
(define-read-only (get-package-record (package-name (string-ascii 100)))
  (match (map-get? package-records { package-name: package-name })
    record (ok record)
    ERR_PACKAGE_NOT_FOUND
  )
)

;; Get developer sanity metrics
(define-read-only (get-developer-sanity (developer principal))
  (match (map-get? developer-metrics { developer: developer })
    metrics (ok metrics)
    (ok { packages-installed: u0, total-deps-added: u0, sanity-score: u100, last-activity: u0 })
  )
)

;; Get package impact data
(define-read-only (get-package-impact (package-name (string-ascii 100)))
  (match (map-get? package-impact { package-name: package-name })
    impact (ok impact)
    ERR_PACKAGE_NOT_FOUND
  )
)

;; Get historical snapshot
(define-read-only (get-history-snapshot (package-name (string-ascii 100)) (timestamp uint))
  (match (map-get? package-history { package-name: package-name, timestamp: timestamp })
    history (ok history)
    ERR_PACKAGE_NOT_FOUND
  )
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-packages: (var-get total-packages-tracked),
    total-dependencies: (var-get total-dependencies-recorded),
    tracking-enabled: (var-get tracking-enabled),
    administrator: (var-get contract-administrator)
  })
)

;; Check if tracking is active
(define-read-only (is-tracking-enabled)
  (ok (var-get tracking-enabled))
)

;; Get current administrator
(define-read-only (get-administrator)
  (ok (var-get contract-administrator))
)
