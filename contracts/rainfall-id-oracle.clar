;; Rainfall Intensity-Duration Oracle Contract
;; Monitors radar rainfall, soil saturation, and slope angle data to determine landslide risk

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-data (err u101))
(define-constant err-reading-not-found (err u102))
(define-constant err-threshold-exceeded (err u103))
(define-constant err-invalid-location (err u104))
(define-constant err-stale-data (err u105))

;; Data Variables
(define-data-var rainfall-threshold uint u50) ;; mm/hour threshold
(define-data-var duration-threshold uint u24) ;; hours
(define-data-var saturation-threshold uint u80) ;; percentage
(define-data-var slope-critical-angle uint u35) ;; degrees
(define-data-var max-data-age uint u7200) ;; 2 hours in blocks (~10 min blocks)

;; Data Maps
(define-map rainfall-readings
    { location-id: (string-ascii 50), timestamp: uint }
    {
        intensity: uint,          ;; mm/hour
        duration: uint,           ;; hours
        cumulative: uint,         ;; total mm
        recorded-at: uint         ;; block height
    }
)

(define-map soil-conditions
    { location-id: (string-ascii 50) }
    {
        saturation: uint,         ;; percentage (0-100)
        moisture-content: uint,   ;; percentage
        last-updated: uint        ;; block height
    }
)

(define-map slope-data
    { location-id: (string-ascii 50) }
    {
        angle: uint,              ;; degrees (0-90)
        aspect: (string-ascii 10), ;; N, S, E, W, NE, NW, SE, SW
        elevation: uint,          ;; meters above sea level
        verified: bool
    }
)

(define-map id-curve-status
    { location-id: (string-ascii 50) }
    {
        curve-exceeded: bool,
        exceedance-level: uint,   ;; percentage above threshold
        risk-score: uint,         ;; 0-100 composite risk
        last-assessment: uint     ;; block height
    }
)

(define-map authorized-oracles
    { oracle-address: principal }
    { active: bool, total-reports: uint }
)

;; Authorization Functions

(define-public (add-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-oracles
            { oracle-address: oracle }
            { active: true, total-reports: u0 }
        ))
    )
)

(define-public (remove-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-oracles
            { oracle-address: oracle }
            { active: false, total-reports: u0 }
        ))
    )
)

(define-read-only (is-authorized-oracle (oracle principal))
    (default-to false
        (get active (map-get? authorized-oracles { oracle-address: oracle }))
    )
)

;; Data Submission Functions

(define-public (submit-rainfall-reading 
    (location (string-ascii 50))
    (intensity uint)
    (duration uint)
    (cumulative uint))
    (begin
        (asserts! (is-authorized-oracle tx-sender) err-owner-only)
        (asserts! (> intensity u0) err-invalid-data)
        (asserts! (> duration u0) err-invalid-data)
        
        (map-set rainfall-readings
            { location-id: location, timestamp: stacks-block-height }
            {
                intensity: intensity,
                duration: duration,
                cumulative: cumulative,
                recorded-at: stacks-block-height
            }
        )
        
        ;; Update oracle report count
        (let ((oracle-data (unwrap! (map-get? authorized-oracles { oracle-address: tx-sender })
                                    err-owner-only)))
            (map-set authorized-oracles
                { oracle-address: tx-sender }
                { active: true, total-reports: (+ (get total-reports oracle-data) u1) }
            )
        )
        
        (ok true)
    )
)

(define-public (update-soil-conditions
    (location (string-ascii 50))
    (saturation uint)
    (moisture uint))
    (begin
        (asserts! (is-authorized-oracle tx-sender) err-owner-only)
        (asserts! (<= saturation u100) err-invalid-data)
        (asserts! (<= moisture u100) err-invalid-data)
        
        (ok (map-set soil-conditions
            { location-id: location }
            {
                saturation: saturation,
                moisture-content: moisture,
                last-updated: stacks-block-height
            }
        ))
    )
)

(define-public (register-slope-data
    (location (string-ascii 50))
    (angle uint)
    (aspect (string-ascii 10))
    (elevation uint))
    (begin
        (asserts! (is-authorized-oracle tx-sender) err-owner-only)
        (asserts! (<= angle u90) err-invalid-data)
        (asserts! (> elevation u0) err-invalid-data)
        
        (ok (map-set slope-data
            { location-id: location }
            {
                angle: angle,
                aspect: aspect,
                elevation: elevation,
                verified: true
            }
        ))
    )
)

;; ID Curve Analysis Functions

(define-public (calculate-id-curve-status (location (string-ascii 50)))
    (let (
        (rainfall (unwrap! (get-latest-rainfall location) err-reading-not-found))
        (soil (unwrap! (map-get? soil-conditions { location-id: location }) err-reading-not-found))
        (slope (unwrap! (map-get? slope-data { location-id: location }) err-reading-not-found))
        (intensity (get intensity rainfall))
        (duration (get duration rainfall))
        (saturation (get saturation soil))
        (slope-angle (get angle slope))
    )
        ;; Check if data is fresh
        (asserts! (< (- stacks-block-height (get recorded-at rainfall)) (var-get max-data-age)) 
                  err-stale-data)
        
        ;; Calculate if ID curve is exceeded
        (let (
            (curve-exceeded (and 
                (>= intensity (var-get rainfall-threshold))
                (>= duration (var-get duration-threshold))
            ))
            (exceedance-pct (if curve-exceeded
                (/ (* (- intensity (var-get rainfall-threshold)) u100) (var-get rainfall-threshold))
                u0
            ))
            (risk-score (calculate-composite-risk intensity duration saturation slope-angle))
        )
            (map-set id-curve-status
                { location-id: location }
                {
                    curve-exceeded: curve-exceeded,
                    exceedance-level: exceedance-pct,
                    risk-score: risk-score,
                    last-assessment: stacks-block-height
                }
            )
            
            (ok {
                exceeded: curve-exceeded,
                exceedance: exceedance-pct,
                risk: risk-score
            })
        )
    )
)

(define-private (calculate-composite-risk 
    (intensity uint)
    (duration uint)
    (saturation uint)
    (slope-angle uint))
    (let (
        (intensity-score (if (> (/ (* intensity u100) (var-get rainfall-threshold)) u100) u100 (/ (* intensity u100) (var-get rainfall-threshold))))
        (duration-score (if (> (/ (* duration u100) (var-get duration-threshold)) u100) u100 (/ (* duration u100) (var-get duration-threshold))))
        (saturation-score (if (> (/ (* saturation u100) (var-get saturation-threshold)) u100) u100 (/ (* saturation u100) (var-get saturation-threshold))))
        (slope-score (if (> (/ (* slope-angle u100) (var-get slope-critical-angle)) u100) u100 (/ (* slope-angle u100) (var-get slope-critical-angle))))
    )
        ;; Weighted average: 40% intensity, 25% duration, 20% saturation, 15% slope
        (/ (+ 
            (* intensity-score u40)
            (* duration-score u25)
            (* saturation-score u20)
            (* slope-score u15)
        ) u100)
    )
)

;; Read-Only Functions

(define-read-only (get-latest-rainfall (location (string-ascii 50)))
    (map-get? rainfall-readings { location-id: location, timestamp: stacks-block-height })
)

(define-read-only (get-soil-conditions (location (string-ascii 50)))
    (map-get? soil-conditions { location-id: location })
)

(define-read-only (get-slope-data (location (string-ascii 50)))
    (map-get? slope-data { location-id: location })
)

(define-read-only (get-id-status (location (string-ascii 50)))
    (map-get? id-curve-status { location-id: location })
)

(define-read-only (get-rainfall-threshold)
    (var-get rainfall-threshold)
)

(define-read-only (get-duration-threshold)
    (var-get duration-threshold)
)

(define-read-only (is-location-at-risk (location (string-ascii 50)))
    (match (map-get? id-curve-status { location-id: location })
        status (get curve-exceeded status)
        false
    )
)

;; Configuration Functions

(define-public (update-rainfall-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> new-threshold u0) err-invalid-data)
        (ok (var-set rainfall-threshold new-threshold))
    )
)

(define-public (update-duration-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> new-threshold u0) err-invalid-data)
        (ok (var-set duration-threshold new-threshold))
    )
)

(define-public (update-saturation-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-threshold u100) err-invalid-data)
        (ok (var-set saturation-threshold new-threshold))
    )
)

(define-public (update-slope-critical-angle (new-angle uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-angle u90) err-invalid-data)
        (ok (var-set slope-critical-angle new-angle))
    )
)

