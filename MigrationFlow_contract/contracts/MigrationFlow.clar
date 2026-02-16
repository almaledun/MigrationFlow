;; title: MigrationFlow
;; version: 1.0.0
;; summary: Climate displacement and migration pattern impact on synthetic assets
;; description: A smart contract that tracks climate-induced migration patterns and their impact on synthetic asset valuations

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-unauthorized (err u105))

;; data vars
(define-data-var migration-event-nonce uint u0)
(define-data-var asset-nonce uint u0)
(define-data-var total-displaced-population uint u0)

;; data maps

;; Migration Events - tracks climate displacement events
(define-map migration-events
    { event-id: uint }
    {
        region: (string-ascii 50),
        displaced-count: uint,
        severity-level: uint, ;; 1-10 scale
        timestamp: uint,
        climate-factor: (string-ascii 100), ;; e.g., "flooding", "drought", "extreme-heat"
        reporter: principal,
        verified: bool
    }
)

;; Synthetic Assets - tracks assets affected by migration patterns
(define-map synthetic-assets
    { asset-id: uint }
    {
        name: (string-ascii 50),
        owner: principal,
        base-value: uint,
        current-value: uint,
        region: (string-ascii 50),
        impact-multiplier: uint, ;; percentage (100 = 1.00x)
        created-at: uint,
        active: bool
    }
)

;; Asset Impact Tracking - links migration events to assets
(define-map asset-impacts
    { asset-id: uint, event-id: uint }
    {
        value-change: int,
        impact-percentage: int,
        applied-at: uint
    }
)

;; User balances for synthetic assets
(define-map asset-balances
    { owner: principal, asset-id: uint }
    { balance: uint }
)

;; Migration pattern statistics by region
(define-map region-statistics
    { region: (string-ascii 50) }
    {
        total-events: uint,
        total-displaced: uint,
        average-severity: uint,
        last-updated: uint
    }
)

;; public functions

;; Report a new migration event
(define-public (report-migration-event
    (region (string-ascii 50))
    (displaced-count uint)
    (severity-level uint)
    (climate-factor (string-ascii 100)))
    (let
        (
            (event-id (+ (var-get migration-event-nonce) u1))
            (current-block stacks-block-height)
        )
        (asserts! (<= severity-level u10) err-invalid-amount)
        (asserts! (> displaced-count u0) err-invalid-amount)

        ;; Store migration event
        (map-set migration-events
            { event-id: event-id }
            {
                region: region,
                displaced-count: displaced-count,
                severity-level: severity-level,
                timestamp: current-block,
                climate-factor: climate-factor,
                reporter: tx-sender,
                verified: false
            }
        )

        ;; Update nonce and total displaced population
        (var-set migration-event-nonce event-id)
        (var-set total-displaced-population
            (+ (var-get total-displaced-population) displaced-count))

        ;; Update region statistics
        (update-region-stats region displaced-count severity-level)

        (ok event-id)
    )
)

;; Verify a migration event (owner only)
(define-public (verify-migration-event (event-id uint))
    (let
        (
            (event (unwrap! (map-get? migration-events { event-id: event-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        (map-set migration-events
            { event-id: event-id }
            (merge event { verified: true })
        )

        (ok true)
    )
)

;; Create a new synthetic asset
(define-public (create-synthetic-asset
    (name (string-ascii 50))
    (region (string-ascii 50))
    (base-value uint)
    (initial-supply uint))
    (let
        (
            (asset-id (+ (var-get asset-nonce) u1))
        )
        (asserts! (> base-value u0) err-invalid-amount)
        (asserts! (> initial-supply u0) err-invalid-amount)

        ;; Create the asset
        (map-set synthetic-assets
            { asset-id: asset-id }
            {
                name: name,
                owner: tx-sender,
                base-value: base-value,
                current-value: base-value,
                region: region,
                impact-multiplier: u100,
                created-at: stacks-block-height,
                active: true
            }
        )

        ;; Set initial balance for creator
        (map-set asset-balances
            { owner: tx-sender, asset-id: asset-id }
            { balance: initial-supply }
        )

        (var-set asset-nonce asset-id)
        (ok asset-id)
    )
)

;; Apply migration event impact to an asset
(define-public (apply-event-impact (asset-id uint) (event-id uint))
    (let
        (
            (asset (unwrap! (map-get? synthetic-assets { asset-id: asset-id }) err-not-found))
            (event (unwrap! (map-get? migration-events { event-id: event-id }) err-not-found))
            (impact-calc (calculate-impact
                (get severity-level event)
                (get displaced-count event)
                (get base-value asset)))
        )
        ;; Only verified events can impact assets
        (asserts! (get verified event) err-unauthorized)

        ;; Check if regions match or adjacent (simplified: same region for now)
        (asserts! (is-eq (get region asset) (get region event)) err-unauthorized)

        ;; Calculate new value
        (let
            (
                (new-value (if (>= impact-calc 0)
                    (+ (get current-value asset) (to-uint impact-calc))
                    (if (> (get current-value asset) (to-uint (* impact-calc -1)))
                        (- (get current-value asset) (to-uint (* impact-calc -1)))
                        u0)))
                (impact-pct (/ (* impact-calc 100) (to-int (get base-value asset))))
            )

            ;; Update asset value
            (map-set synthetic-assets
                { asset-id: asset-id }
                (merge asset { current-value: new-value })
            )

            ;; Record the impact
            (map-set asset-impacts
                { asset-id: asset-id, event-id: event-id }
                {
                    value-change: impact-calc,
                    impact-percentage: impact-pct,
                    applied-at: stacks-block-height
                }
            )

            (ok { new-value: new-value, impact: impact-calc })
        )
    )
)

;; Transfer synthetic asset tokens
(define-public (transfer-asset (asset-id uint) (amount uint) (recipient principal))
    (let
        (
            (sender-balance (get-asset-balance tx-sender asset-id))
            (recipient-balance (get-asset-balance recipient asset-id))
        )
        (asserts! (>= sender-balance amount) err-insufficient-balance)
        (asserts! (> amount u0) err-invalid-amount)

        ;; Update sender balance
        (map-set asset-balances
            { owner: tx-sender, asset-id: asset-id }
            { balance: (- sender-balance amount) }
        )

        ;; Update recipient balance
        (map-set asset-balances
            { owner: recipient, asset-id: asset-id }
            { balance: (+ recipient-balance amount) }
        )

        (ok true)
    )
)

;; Deactivate an asset (owner only)
(define-public (deactivate-asset (asset-id uint))
    (let
        (
            (asset (unwrap! (map-get? synthetic-assets { asset-id: asset-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get owner asset)) err-owner-only)

        (map-set synthetic-assets
            { asset-id: asset-id }
            (merge asset { active: false })
        )

        (ok true)
    )
)

;; read only functions

;; Get migration event details
(define-read-only (get-migration-event (event-id uint))
    (map-get? migration-events { event-id: event-id })
)

;; Get synthetic asset details
(define-read-only (get-synthetic-asset (asset-id uint))
    (map-get? synthetic-assets { asset-id: asset-id })
)

;; Get asset balance for an owner
(define-read-only (get-asset-balance (owner principal) (asset-id uint))
    (default-to u0
        (get balance (map-get? asset-balances { owner: owner, asset-id: asset-id }))
    )
)

;; Get impact record
(define-read-only (get-asset-impact (asset-id uint) (event-id uint))
    (map-get? asset-impacts { asset-id: asset-id, event-id: event-id })
)

;; Get region statistics
(define-read-only (get-region-stats (region (string-ascii 50)))
    (map-get? region-statistics { region: region })
)

;; Get total displaced population globally
(define-read-only (get-total-displaced)
    (var-get total-displaced-population)
)

;; Get current event nonce
(define-read-only (get-event-count)
    (var-get migration-event-nonce)
)

;; Get current asset count
(define-read-only (get-asset-count)
    (var-get asset-nonce)
)

;; private functions

;; Calculate impact of migration event on asset value
(define-private (calculate-impact (severity uint) (displaced uint) (base-value uint))
    (let
        (
            ;; Impact formula: (severity * displaced / 1000) as percentage of base value
            (impact-factor (/ (* severity displaced) u1000))
            (value-change (/ (* base-value impact-factor) u100))
        )
        ;; Return negative impact (migration generally reduces asset value)
        (* -1 (to-int value-change))
    )
)

;; Update region statistics
(define-private (update-region-stats (region (string-ascii 50)) (displaced uint) (severity uint))
    (let
        (
            (current-stats (default-to
                { total-events: u0, total-displaced: u0, average-severity: u0, last-updated: u0 }
                (map-get? region-statistics { region: region })))
            (new-total-events (+ (get total-events current-stats) u1))
            (new-total-displaced (+ (get total-displaced current-stats) displaced))
            (new-avg-severity (/ (+ (* (get average-severity current-stats) (get total-events current-stats)) severity) new-total-events))
        )
        (map-set region-statistics
            { region: region }
            {
                total-events: new-total-events,
                total-displaced: new-total-displaced,
                average-severity: new-avg-severity,
                last-updated: stacks-block-height
            }
        )
        true
    )
)
