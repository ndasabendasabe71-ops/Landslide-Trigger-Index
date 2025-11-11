;; Trigger Payouts Contract
;; Executes automatic payouts when ID curve exceedance events occur in high-risk areas
;; Manages community disaster fund distribution

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u300))
(define-constant err-insufficient-funds (err u301))
(define-constant err-invalid-amount (err u302))
(define-constant err-already-claimed (err u303))
(define-constant err-not-triggered (err u304))
(define-constant err-invalid-beneficiary (err u305))
(define-constant err-cooldown-active (err u306))
(define-constant err-payout-failed (err u307))

;; Payout tier constants (micro-STX)
(define-constant payout-tier-low u1000000)      ;; 1 STX
(define-constant payout-tier-moderate u3000000) ;; 3 STX
(define-constant payout-tier-high u5000000)     ;; 5 STX
(define-constant payout-tier-critical u10000000) ;; 10 STX

;; Data Variables
(define-data-var total-fund-balance uint u0)
(define-data-var total-payouts-made uint u0)
(define-data-var total-claims-processed uint u0)
(define-data-var cooldown-period uint u144)  ;; ~24 hours in blocks
(define-data-var min-risk-score-for-payout uint u60)
(define-data-var emergency-mode bool false)

;; Data Maps

(define-map community-registrations
    { community-id: (string-ascii 50) }
    {
        area-id: (string-ascii 50),
        beneficiary: principal,
        total-members: uint,
        active: bool,
        registered-at: uint
    }
)

(define-map trigger-events
    { event-id: uint }
    {
        area-id: (string-ascii 50),
        triggered-at: uint,
        risk-score: uint,
        exceedance-level: uint,
        payout-tier: uint,
        processed: bool
    }
)

(define-map payout-claims
    { community-id: (string-ascii 50), event-id: uint }
    {
        claimed: bool,
        claim-amount: uint,
        claimed-at: uint,
        beneficiary: principal
    }
)

(define-map community-payout-history
    { community-id: (string-ascii 50) }
    {
        total-received: uint,
        claim-count: uint,
        last-claim-at: uint
    }
)

(define-map fund-contributors
    { contributor: principal }
    {
        total-contributed: uint,
        contribution-count: uint,
        first-contribution: uint
    }
)

(define-data-var event-nonce uint u0)

;; Fund Management Functions

(define-public (contribute-to-fund (amount uint))
    (begin
        (asserts! (> amount u0) err-invalid-amount)
        
        ;; Transfer STX to contract
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        
        ;; Update fund balance
        (var-set total-fund-balance (+ (var-get total-fund-balance) amount))
        
        ;; Update contributor record
        (match (map-get? fund-contributors { contributor: tx-sender })
            existing (map-set fund-contributors
                { contributor: tx-sender }
                {
                    total-contributed: (+ (get total-contributed existing) amount),
                    contribution-count: (+ (get contribution-count existing) u1),
                    first-contribution: (get first-contribution existing)
                }
            )
            (map-set fund-contributors
                { contributor: tx-sender }
                {
                    total-contributed: amount,
                    contribution-count: u1,
                    first-contribution: stacks-block-height
                }
            )
        )
        
        (ok amount)
    )
)

(define-public (emergency-withdraw (amount uint) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= amount (var-get total-fund-balance)) err-insufficient-funds)
        (asserts! (var-get emergency-mode) err-not-triggered)
        
        (try! (as-contract (stx-transfer? amount tx-sender recipient)))
        (var-set total-fund-balance (- (var-get total-fund-balance) amount))
        
        (ok amount)
    )
)

;; Community Registration

(define-public (register-community
    (community-id (string-ascii 50))
    (area-id (string-ascii 50))
    (beneficiary principal)
    (members uint))
    (begin
        (asserts! (> members u0) err-invalid-amount)
        (asserts! (is-none (map-get? community-registrations { community-id: community-id })) 
                  err-already-claimed)
        
        (ok (map-set community-registrations
            { community-id: community-id }
            {
                area-id: area-id,
                beneficiary: beneficiary,
                total-members: members,
                active: true,
                registered-at: stacks-block-height
            }
        ))
    )
)

;; Trigger Event Functions

(define-public (create-trigger-event
    (area-id (string-ascii 50))
    (risk-score uint)
    (exceedance uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (>= risk-score (var-get min-risk-score-for-payout)) err-not-triggered)
        
        (let ((event-id (var-get event-nonce))
              (tier (calculate-payout-tier risk-score exceedance)))
            
            (map-set trigger-events
                { event-id: event-id }
                {
                    area-id: area-id,
                    triggered-at: stacks-block-height,
                    risk-score: risk-score,
                    exceedance-level: exceedance,
                    payout-tier: tier,
                    processed: false
                }
            )
            
            (var-set event-nonce (+ event-id u1))
            (ok event-id)
        )
    )
)

(define-public (claim-payout (community-id (string-ascii 50)) (event-id uint))
    (let (
        (community (unwrap! (map-get? community-registrations { community-id: community-id })
                            err-invalid-beneficiary))
        (event (unwrap! (map-get? trigger-events { event-id: event-id })
                        err-not-triggered))
        (history (default-to 
            { total-received: u0, claim-count: u0, last-claim-at: u0 }
            (map-get? community-payout-history { community-id: community-id })))
    )
        ;; Validations
        (asserts! (get active community) err-invalid-beneficiary)
        (asserts! (is-eq (get area-id community) (get area-id event)) err-not-triggered)
        (asserts! (is-none (map-get? payout-claims 
                    { community-id: community-id, event-id: event-id }))
                  err-already-claimed)
        
        ;; Check cooldown period
        (asserts! (or (is-eq (get last-claim-at history) u0)
                      (>= (- stacks-block-height (get last-claim-at history)) (var-get cooldown-period)))
                  err-cooldown-active)
        
        ;; Calculate payout amount
        (let ((payout-amount (get payout-tier event)))
            (asserts! (<= payout-amount (var-get total-fund-balance)) err-insufficient-funds)
            
            ;; Execute payout
            (try! (as-contract (stx-transfer? payout-amount tx-sender (get beneficiary community))))
            
            ;; Update records
            (map-set payout-claims
                { community-id: community-id, event-id: event-id }
                {
                    claimed: true,
                    claim-amount: payout-amount,
                    claimed-at: stacks-block-height,
                    beneficiary: (get beneficiary community)
                }
            )
            
            (map-set community-payout-history
                { community-id: community-id }
                {
                    total-received: (+ (get total-received history) payout-amount),
                    claim-count: (+ (get claim-count history) u1),
                    last-claim-at: stacks-block-height
                }
            )
            
            ;; Update global stats
            (var-set total-fund-balance (- (var-get total-fund-balance) payout-amount))
            (var-set total-payouts-made (+ (var-get total-payouts-made) payout-amount))
            (var-set total-claims-processed (+ (var-get total-claims-processed) u1))
            
            (ok payout-amount)
        )
    )
)

;; Helper Functions

(define-private (calculate-payout-tier (risk-score uint) (exceedance uint))
    (let ((combined-score (+ risk-score (/ exceedance u2))))
        (if (>= combined-score u90)
            payout-tier-critical
            (if (>= combined-score u75)
                payout-tier-high
                (if (>= combined-score u60)
                    payout-tier-moderate
                    payout-tier-low
                )
            )
        )
    )
)

;; Read-Only Functions

(define-read-only (get-fund-balance)
    (var-get total-fund-balance)
)

(define-read-only (get-total-payouts)
    (var-get total-payouts-made)
)

(define-read-only (get-total-claims)
    (var-get total-claims-processed)
)

(define-read-only (get-community-info (community-id (string-ascii 50)))
    (map-get? community-registrations { community-id: community-id })
)

(define-read-only (get-trigger-event (event-id uint))
    (map-get? trigger-events { event-id: event-id })
)

(define-read-only (get-claim-status (community-id (string-ascii 50)) (event-id uint))
    (map-get? payout-claims { community-id: community-id, event-id: event-id })
)

(define-read-only (get-community-history (community-id (string-ascii 50)))
    (map-get? community-payout-history { community-id: community-id })
)

(define-read-only (get-contributor-info (contributor principal))
    (map-get? fund-contributors { contributor: contributor })
)

(define-read-only (can-claim (community-id (string-ascii 50)) (event-id uint))
    (let (
        (community (map-get? community-registrations { community-id: community-id }))
        (event (map-get? trigger-events { event-id: event-id }))
        (existing-claim (map-get? payout-claims { community-id: community-id, event-id: event-id }))
    )
        (and
            (is-some community)
            (is-some event)
            (is-none existing-claim)
        )
    )
)

(define-read-only (get-cooldown-remaining (community-id (string-ascii 50)))
    (match (map-get? community-payout-history { community-id: community-id })
        history
            (let ((last-claim (get last-claim-at history))
                  (cooldown (var-get cooldown-period)))
                (if (is-eq last-claim u0)
                    u0
                    (let ((elapsed (- stacks-block-height last-claim)))
                        (if (>= elapsed cooldown)
                            u0
                            (- cooldown elapsed)
                        )
                    )
                )
            )
        u0
    )
)

;; Administrative Functions

(define-public (update-cooldown-period (new-period uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set cooldown-period new-period))
    )
)

(define-public (update-min-risk-score (new-score uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-score u100) err-invalid-amount)
        (ok (var-set min-risk-score-for-payout new-score))
    )
)

(define-public (toggle-emergency-mode)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set emergency-mode (not (var-get emergency-mode))))
    )
)

(define-public (deactivate-community (community-id (string-ascii 50)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (let ((community (unwrap! (map-get? community-registrations { community-id: community-id })
                                  err-invalid-beneficiary)))
            (ok (map-set community-registrations
                { community-id: community-id }
                (merge community { active: false })
            ))
        )
    )
)

