;; Susceptibility Map Contract
;; Manages geographical risk assessment for landslide susceptibility
;; Tracks lithology, land cover, road cuts, and other risk factors

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-data (err u201))
(define-constant err-area-not-found (err u202))
(define-constant err-invalid-risk-level (err u203))
(define-constant err-already-exists (err u204))
(define-constant err-unauthorized (err u205))

;; Risk Level Constants
(define-constant risk-very-low u1)
(define-constant risk-low u2)
(define-constant risk-moderate u3)
(define-constant risk-high u4)
(define-constant risk-very-high u5)

;; Data Variables
(define-data-var total-areas-registered uint u0)
(define-data-var high-risk-threshold uint u70) ;; score threshold for high risk
(define-data-var moderate-risk-threshold uint u50)

;; Data Maps

(define-map area-registry
    { area-id: (string-ascii 50) }
    {
        name: (string-ascii 100),
        latitude: int,           ;; multiplied by 1000000 for precision
        longitude: int,          ;; multiplied by 1000000 for precision
        registered-at: uint,
        active: bool
    }
)

(define-map lithology-data
    { area-id: (string-ascii 50) }
    {
        rock-type: (string-ascii 50),  ;; sedimentary, igneous, metamorphic
        weathering-degree: uint,        ;; 0-100 scale
        permeability: uint,             ;; 0-100 scale
        stability-score: uint           ;; 0-100 (higher = more stable)
    }
)

(define-map land-cover-data
    { area-id: (string-ascii 50) }
    {
        cover-type: (string-ascii 50),  ;; forest, agricultural, urban, barren
        vegetation-density: uint,        ;; 0-100 percentage
        root-strength: uint,             ;; 0-100 scale
        protection-score: uint           ;; 0-100 (higher = better protection)
    }
)

(define-map infrastructure-risks
    { area-id: (string-ascii 50) }
    {
        has-road-cuts: bool,
        cut-slope-angle: uint,           ;; degrees
        drainage-quality: uint,          ;; 0-100 (higher = better)
        infrastructure-risk: uint        ;; 0-100 (higher = more risk)
    }
)

(define-map composite-risk-assessment
    { area-id: (string-ascii 50) }
    {
        overall-score: uint,             ;; 0-100
        risk-level: uint,                ;; 1-5 (very-low to very-high)
        contributing-factors: (list 5 uint), ;; scores for each factor
        last-updated: uint,
        validated: bool
    }
)

(define-map area-classifications
    { risk-level: uint }
    { count: uint }
)

(define-map authorized-assessors
    { assessor: principal }
    { authorized: bool, areas-assessed: uint }
)

;; Authorization Functions

(define-public (authorize-assessor (assessor principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-assessors
            { assessor: assessor }
            { authorized: true, areas-assessed: u0 }
        ))
    )
)

(define-public (revoke-assessor (assessor principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-assessors
            { assessor: assessor }
            { authorized: false, areas-assessed: u0 }
        ))
    )
)

(define-read-only (is-authorized-assessor (assessor principal))
    (default-to false
        (get authorized (map-get? authorized-assessors { assessor: assessor }))
    )
)

;; Area Registration Functions

(define-public (register-area
    (area-id (string-ascii 50))
    (name (string-ascii 100))
    (latitude int)
    (longitude int))
    (begin
        (asserts! (is-authorized-assessor tx-sender) err-unauthorized)
        (asserts! (is-none (map-get? area-registry { area-id: area-id })) err-already-exists)
        
        (map-set area-registry
            { area-id: area-id }
            {
                name: name,
                latitude: latitude,
                longitude: longitude,
                registered-at: stacks-block-height,
                active: true
            }
        )
        
        (var-set total-areas-registered (+ (var-get total-areas-registered) u1))
        (ok true)
    )
)

;; Risk Factor Assessment Functions

(define-public (assess-lithology
    (area-id (string-ascii 50))
    (rock-type (string-ascii 50))
    (weathering uint)
    (permeability uint)
    (stability uint))
    (begin
        (asserts! (is-authorized-assessor tx-sender) err-unauthorized)
        (asserts! (is-some (map-get? area-registry { area-id: area-id })) err-area-not-found)
        (asserts! (<= weathering u100) err-invalid-data)
        (asserts! (<= permeability u100) err-invalid-data)
        (asserts! (<= stability u100) err-invalid-data)
        
        (ok (map-set lithology-data
            { area-id: area-id }
            {
                rock-type: rock-type,
                weathering-degree: weathering,
                permeability: permeability,
                stability-score: stability
            }
        ))
    )
)

(define-public (assess-land-cover
    (area-id (string-ascii 50))
    (cover-type (string-ascii 50))
    (vegetation uint)
    (root-strength uint)
    (protection uint))
    (begin
        (asserts! (is-authorized-assessor tx-sender) err-unauthorized)
        (asserts! (is-some (map-get? area-registry { area-id: area-id })) err-area-not-found)
        (asserts! (<= vegetation u100) err-invalid-data)
        (asserts! (<= root-strength u100) err-invalid-data)
        (asserts! (<= protection u100) err-invalid-data)
        
        (ok (map-set land-cover-data
            { area-id: area-id }
            {
                cover-type: cover-type,
                vegetation-density: vegetation,
                root-strength: root-strength,
                protection-score: protection
            }
        ))
    )
)

(define-public (assess-infrastructure
    (area-id (string-ascii 50))
    (has-cuts bool)
    (cut-angle uint)
    (drainage uint)
    (infra-risk uint))
    (begin
        (asserts! (is-authorized-assessor tx-sender) err-unauthorized)
        (asserts! (is-some (map-get? area-registry { area-id: area-id })) err-area-not-found)
        (asserts! (<= cut-angle u90) err-invalid-data)
        (asserts! (<= drainage u100) err-invalid-data)
        (asserts! (<= infra-risk u100) err-invalid-data)
        
        (ok (map-set infrastructure-risks
            { area-id: area-id }
            {
                has-road-cuts: has-cuts,
                cut-slope-angle: cut-angle,
                drainage-quality: drainage,
                infrastructure-risk: infra-risk
            }
        ))
    )
)

;; Composite Risk Calculation

(define-public (calculate-composite-risk (area-id (string-ascii 50)))
    (let (
        (area (unwrap! (map-get? area-registry { area-id: area-id }) err-area-not-found))
        (lithology (unwrap! (map-get? lithology-data { area-id: area-id }) err-invalid-data))
        (land-cover (unwrap! (map-get? land-cover-data { area-id: area-id }) err-invalid-data))
        (infrastructure (unwrap! (map-get? infrastructure-risks { area-id: area-id }) err-invalid-data))
    )
        (let (
            (litho-risk (calculate-lithology-risk lithology))
            (cover-risk (calculate-land-cover-risk land-cover))
            (infra-risk (get infrastructure-risk infrastructure))
            (overall (calculate-overall-risk litho-risk cover-risk infra-risk))
            (risk-level (determine-risk-level overall))
        )
            (map-set composite-risk-assessment
                { area-id: area-id }
                {
                    overall-score: overall,
                    risk-level: risk-level,
                    contributing-factors: (list litho-risk cover-risk infra-risk u0 u0),
                    last-updated: stacks-block-height,
                    validated: true
                }
            )
            
            ;; Update risk level count
            (update-risk-level-count risk-level)
            
            (ok { score: overall, level: risk-level })
        )
    )
)

(define-private (calculate-lithology-risk (litho {rock-type: (string-ascii 50), weathering-degree: uint, permeability: uint, stability-score: uint}))
    ;; Higher weathering and permeability = higher risk
    ;; Lower stability = higher risk
    (/ (+ 
        (get weathering-degree litho)
        (get permeability litho)
        (- u100 (get stability-score litho))
    ) u3)
)

(define-private (calculate-land-cover-risk (cover {cover-type: (string-ascii 50), vegetation-density: uint, root-strength: uint, protection-score: uint}))
    ;; Lower vegetation and protection = higher risk
    (/ (+
        (- u100 (get vegetation-density cover))
        (- u100 (get root-strength cover))
        (- u100 (get protection-score cover))
    ) u3)
)

(define-private (calculate-overall-risk (litho-risk uint) (cover-risk uint) (infra-risk uint))
    ;; Weighted average: 40% lithology, 35% land cover, 25% infrastructure
    (/ (+
        (* litho-risk u40)
        (* cover-risk u35)
        (* infra-risk u25)
    ) u100)
)

(define-private (determine-risk-level (score uint))
    (if (>= score u80)
        risk-very-high
        (if (>= score (var-get high-risk-threshold))
            risk-high
            (if (>= score (var-get moderate-risk-threshold))
                risk-moderate
                (if (>= score u30)
                    risk-low
                    risk-very-low
                )
            )
        )
    )
)

(define-private (update-risk-level-count (level uint))
    (let ((current-count (default-to u0 (get count (map-get? area-classifications { risk-level: level })))))
        (map-set area-classifications
            { risk-level: level }
            { count: (+ current-count u1) }
        )
    )
)

;; Read-Only Functions

(define-read-only (get-area-info (area-id (string-ascii 50)))
    (map-get? area-registry { area-id: area-id })
)

(define-read-only (get-area-risk (area-id (string-ascii 50)))
    (map-get? composite-risk-assessment { area-id: area-id })
)

(define-read-only (get-lithology (area-id (string-ascii 50)))
    (map-get? lithology-data { area-id: area-id })
)

(define-read-only (get-land-cover (area-id (string-ascii 50)))
    (map-get? land-cover-data { area-id: area-id })
)

(define-read-only (get-infrastructure (area-id (string-ascii 50)))
    (map-get? infrastructure-risks { area-id: area-id })
)

(define-read-only (get-total-areas)
    (var-get total-areas-registered)
)

(define-read-only (get-risk-level-count (level uint))
    (default-to u0 (get count (map-get? area-classifications { risk-level: level })))
)

(define-read-only (is-high-risk-area (area-id (string-ascii 50)))
    (match (map-get? composite-risk-assessment { area-id: area-id })
        assessment (>= (get risk-level assessment) risk-high)
        false
    )
)

;; Configuration Functions

(define-public (update-high-risk-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-threshold u100) err-invalid-data)
        (ok (var-set high-risk-threshold new-threshold))
    )
)

(define-public (update-moderate-risk-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-threshold u100) err-invalid-data)
        (ok (var-set moderate-risk-threshold new-threshold))
    )
)

(define-public (deactivate-area (area-id (string-ascii 50)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (let ((area (unwrap! (map-get? area-registry { area-id: area-id }) err-area-not-found)))
            (ok (map-set area-registry
                { area-id: area-id }
                (merge area { active: false })
            ))
        )
    )
)

