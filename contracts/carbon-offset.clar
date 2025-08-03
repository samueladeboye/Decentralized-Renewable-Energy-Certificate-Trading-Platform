;; Carbon Offset Calculation Contract
;; Converts renewable energy production into verified carbon reduction credits

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u500))
(define-constant ERR-INVALID-INPUT (err u501))
(define-constant ERR-OFFSET-NOT-FOUND (err u502))
(define-constant ERR-INSUFFICIENT-CREDITS (err u503))
(define-constant ERR-INVALID-REGION (err u504))
(define-constant ERR-CREDIT-RETIRED (err u505))

;; Data Variables
(define-data-var next-offset-id uint u1)
(define-data-var total-carbon-credits uint u0)
(define-data-var total-credits-retired uint u0)

;; Regional emission factors (kg CO2 per MWh)
;; Simplified factors - in practice these would be more complex and updated regularly
(define-map emission-factors (string-ascii 20) uint)

;; Data Maps
(define-map carbon-offsets uint {
  producer: principal,
  energy-source: (string-ascii 20),
  region: (string-ascii 20),
  mwh-production: uint,
  co2-avoided-kg: uint,
  carbon-credits: uint,
  calculation-date: uint,
  vintage-year: uint,
  verified: bool,
  retired: bool
})

(define-map carbon-credit-ownership uint principal)
(define-map user-carbon-balance principal uint)

(define-map offset-calculations uint {
  offset-id: uint,
  baseline-emission-factor: uint,
  renewable-emission-factor: uint,
  net-emission-reduction: uint,
  calculation-method: (string-ascii 50)
})

;; Initialize emission factors (kg CO2 per MWh)
(map-set emission-factors "grid-average" u500000) ;; 500 kg CO2/MWh
(map-set emission-factors "coal-heavy" u800000)   ;; 800 kg CO2/MWh
(map-set emission-factors "gas-heavy" u400000)    ;; 400 kg CO2/MWh
(map-set emission-factors "clean-grid" u200000)   ;; 200 kg CO2/MWh
(map-set emission-factors "solar" u50000)         ;; 50 kg CO2/MWh (lifecycle)
(map-set emission-factors "wind" u20000)          ;; 20 kg CO2/MWh (lifecycle)

;; Public Functions

;; Calculate carbon offset from renewable energy production
(define-public (calculate-carbon-offset (producer principal) (energy-source (string-ascii 20)) (region (string-ascii 20)) (mwh-production uint))
  (let ((offset-id (var-get next-offset-id))
        (current-year (/ block-height u52560))) ;; Approximate blocks per year

    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> mwh-production u0) ERR-INVALID-INPUT)

    (match (map-get? emission-factors region)
      baseline-factor (match (map-get? emission-factors energy-source)
        renewable-factor (begin
          (let ((net-reduction (if (> baseline-factor renewable-factor)
                                 (- baseline-factor renewable-factor)
                                 u0))
                (co2-avoided (* mwh-production net-reduction))
                (carbon-credits (/ co2-avoided u1000))) ;; Convert to tonnes CO2

            (map-set carbon-offsets offset-id {
              producer: producer,
              energy-source: energy-source,
              region: region,
              mwh-production: mwh-production,
              co2-avoided-kg: co2-avoided,
              carbon-credits: carbon-credits,
              calculation-date: block-height,
              vintage-year: current-year,
              verified: false,
              retired: false
            })

            (map-set offset-calculations offset-id {
              offset-id: offset-id,
              baseline-emission-factor: baseline-factor,
              renewable-emission-factor: renewable-factor,
              net-emission-reduction: net-reduction,
              calculation-method: "emission-factor-method"
            })

            ;; Set initial ownership
            (map-set carbon-credit-ownership offset-id producer)

            ;; Update producer's carbon credit balance
            (let ((current-balance (default-to u0 (map-get? user-carbon-balance producer))))
              (map-set user-carbon-balance producer (+ current-balance carbon-credits))
            )

            ;; Update global totals
            (var-set total-carbon-credits (+ (var-get total-carbon-credits) carbon-credits))
            (var-set next-offset-id (+ offset-id u1))

            (ok offset-id)
          )
        )
        ERR-INVALID-INPUT
      )
      ERR-INVALID-REGION
    )
  )
)

;; Verify carbon offset calculation (admin only)
(define-public (verify-carbon-offset (offset-id uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (match (map-get? carbon-offsets offset-id)
      offset (begin
        (map-set carbon-offsets offset-id (merge offset { verified: true }))
        (ok true)
      )
      ERR-OFFSET-NOT-FOUND
    )
  )
)

;; Transfer carbon credits
(define-public (transfer-carbon-credits (offset-id uint) (new-owner principal))
  (match (map-get? carbon-offsets offset-id)
    offset (begin
      (asserts! (get verified offset) ERR-NOT-AUTHORIZED)
      (asserts! (not (get retired offset)) ERR-CREDIT-RETIRED)
      (match (map-get? carbon-credit-ownership offset-id)
        current-owner (begin
          (asserts! (is-eq tx-sender current-owner) ERR-NOT-AUTHORIZED)

          ;; Update ownership
          (map-set carbon-credit-ownership offset-id new-owner)

          ;; Update balances
          (let ((sender-balance (default-to u0 (map-get? user-carbon-balance tx-sender)))
                (receiver-balance (default-to u0 (map-get? user-carbon-balance new-owner)))
                (credit-amount (get carbon-credits offset)))
            (map-set user-carbon-balance tx-sender (- sender-balance credit-amount))
            (map-set user-carbon-balance new-owner (+ receiver-balance credit-amount))
          )

          (ok true)
        )
        ERR-OFFSET-NOT-FOUND
      )
    )
    ERR-OFFSET-NOT-FOUND
  )
)

;; Retire carbon credits (permanent removal)
(define-public (retire-carbon-credits (offset-id uint))
  (match (map-get? carbon-offsets offset-id)
    offset (begin
      (asserts! (get verified offset) ERR-NOT-AUTHORIZED)
      (asserts! (not (get retired offset)) ERR-CREDIT-RETIRED)
      (match (map-get? carbon-credit-ownership offset-id)
        owner (begin
          (asserts! (is-eq tx-sender owner) ERR-NOT-AUTHORIZED)

          ;; Mark as retired
          (map-set carbon-offsets offset-id (merge offset { retired: true }))

          ;; Update user balance
          (let ((user-balance (default-to u0 (map-get? user-carbon-balance tx-sender)))
                (credit-amount (get carbon-credits offset)))
            (map-set user-carbon-balance tx-sender (- user-balance credit-amount))
          )

          ;; Update global retirement counter
          (var-set total-credits-retired (+ (var-get total-credits-retired) (get carbon-credits offset)))

          (ok true)
        )
        ERR-OFFSET-NOT-FOUND
      )
    )
    ERR-OFFSET-NOT-FOUND
  )
)

;; Update emission factor (admin only)
(define-public (update-emission-factor (region-or-source (string-ascii 20)) (new-factor uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> new-factor u0) ERR-INVALID-INPUT)
    (map-set emission-factors region-or-source new-factor)
    (ok true)
  )
)

;; Read-only functions

(define-read-only (get-carbon-offset (offset-id uint))
  (map-get? carbon-offsets offset-id)
)

(define-read-only (get-offset-calculation (offset-id uint))
  (map-get? offset-calculations offset-id)
)

(define-read-only (get-carbon-credit-owner (offset-id uint))
  (map-get? carbon-credit-ownership offset-id)
)

(define-read-only (get-user-carbon-balance (user principal))
  (default-to u0 (map-get? user-carbon-balance user))
)

(define-read-only (get-emission-factor (region-or-source (string-ascii 20)))
  (map-get? emission-factors region-or-source)
)

(define-read-only (get-carbon-credit-stats)
  {
    total-credits-issued: (var-get total-carbon-credits),
    total-credits-retired: (var-get total-credits-retired),
    active-credits: (- (var-get total-carbon-credits) (var-get total-credits-retired))
  }
)

(define-read-only (calculate-potential-offset (energy-source (string-ascii 20)) (region (string-ascii 20)) (mwh-production uint))
  (match (map-get? emission-factors region)
    baseline-factor (match (map-get? emission-factors energy-source)
      renewable-factor (let ((net-reduction (if (> baseline-factor renewable-factor)
                                              (- baseline-factor renewable-factor)
                                              u0))
                             (co2-avoided (* mwh-production net-reduction))
                             (carbon-credits (/ co2-avoided u1000)))
        (ok {
          co2-avoided-kg: co2-avoided,
          carbon-credits: carbon-credits,
          baseline-factor: baseline-factor,
          renewable-factor: renewable-factor
        })
      )
      ERR-INVALID-INPUT
    )
    ERR-INVALID-REGION
  )
)

(define-read-only (is-offset-verified-and-active (offset-id uint))
  (match (map-get? carbon-offsets offset-id)
    offset (and (get verified offset) (not (get retired offset)))
    false
  )
)
