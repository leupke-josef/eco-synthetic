;; title: eco-synthetic
;; version: 1.0.0
;; summary: Synthetic exposure to carbon credit prices without holding physical credits
;; description: This contract allows users to create synthetic positions that track carbon credit prices
;;              using collateral-backed synthetic tokens.

;; traits
;;

;; token definitions
(define-fungible-token synth-carbon)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-insufficient-collateral (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-position-not-found (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-price-not-set (err u105))
(define-constant err-liquidation-not-allowed (err u106))

;; Collateral ratio: 150% (1.5x collateralization requirement)
(define-constant collateral-ratio u150)
(define-constant ratio-precision u100)

;; Liquidation threshold: 120% (positions below this can be liquidated)
(define-constant liquidation-threshold u120)

;; data vars
(define-data-var carbon-price uint u0) ;; Price in micro-STX per carbon credit unit
(define-data-var total-collateral uint u0)
(define-data-var total-synth-supply uint u0)
(define-data-var oracle-authorized principal contract-owner)

;; data maps
;; Track user positions: collateral deposited and synthetic tokens minted
(define-map positions
    { user: principal }
    {
        collateral: uint,
        synth-minted: uint
    }
)

;; public functions

;; Initialize or update the carbon credit price (oracle function)
(define-public (set-carbon-price (new-price uint))
    (begin
        (asserts! (is-eq tx-sender (var-get oracle-authorized)) err-owner-only)
        (asserts! (> new-price u0) err-invalid-amount)
        (ok (var-set carbon-price new-price))
    )
)

;; Update the authorized oracle
(define-public (set-oracle (new-oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set oracle-authorized new-oracle))
    )
)

;; Deposit collateral and mint synthetic carbon tokens
(define-public (mint-synth (collateral-amount uint) (synth-amount uint))
    (let
        (
            (current-position (get-position tx-sender))
            (new-collateral (+ (get collateral current-position) collateral-amount))
            (new-synth (+ (get synth-minted current-position) synth-amount))
            (price (var-get carbon-price))
        )
        ;; Validate inputs
        (asserts! (> collateral-amount u0) err-invalid-amount)
        (asserts! (> synth-amount u0) err-invalid-amount)
        (asserts! (> price u0) err-price-not-set)

        ;; Check collateralization ratio
        (asserts! (is-sufficient-collateral new-collateral new-synth price) err-insufficient-collateral)

        ;; Transfer collateral (STX) to contract
        (try! (stx-transfer? collateral-amount tx-sender (as-contract tx-sender)))

        ;; Mint synthetic tokens
        (try! (ft-mint? synth-carbon synth-amount tx-sender))

        ;; Update position
        (map-set positions
            { user: tx-sender }
            {
                collateral: new-collateral,
                synth-minted: new-synth
            }
        )

        ;; Update totals
        (var-set total-collateral (+ (var-get total-collateral) collateral-amount))
        (var-set total-synth-supply (+ (var-get total-synth-supply) synth-amount))

        (ok { collateral: new-collateral, synth-minted: new-synth })
    )
)

;; Burn synthetic tokens and withdraw collateral
(define-public (burn-synth (synth-amount uint) (collateral-to-withdraw uint))
    (let
        (
            (current-position (get-position tx-sender))
            (current-collateral (get collateral current-position))
            (current-synth (get synth-minted current-position))
            (new-collateral (- current-collateral collateral-to-withdraw))
            (new-synth (- current-synth synth-amount))
            (price (var-get carbon-price))
        )
        ;; Validate inputs
        (asserts! (> synth-amount u0) err-invalid-amount)
        (asserts! (>= current-synth synth-amount) err-insufficient-balance)
        (asserts! (>= current-collateral collateral-to-withdraw) err-insufficient-balance)
        (asserts! (> price u0) err-price-not-set)

        ;; Check if remaining position is still properly collateralized (if not closing entirely)
        (asserts!
            (or
                (is-eq new-synth u0)
                (is-sufficient-collateral new-collateral new-synth price)
            )
            err-insufficient-collateral
        )

        ;; Burn synthetic tokens
        (try! (ft-burn? synth-carbon synth-amount tx-sender))

        ;; Return collateral
        (try! (as-contract (stx-transfer? collateral-to-withdraw tx-sender tx-sender)))

        ;; Update position
        (if (is-eq new-synth u0)
            (map-delete positions { user: tx-sender })
            (map-set positions
                { user: tx-sender }
                {
                    collateral: new-collateral,
                    synth-minted: new-synth
                }
            )
        )

        ;; Update totals
        (var-set total-collateral (- (var-get total-collateral) collateral-to-withdraw))
        (var-set total-synth-supply (- (var-get total-synth-supply) synth-amount))

        (ok { collateral: new-collateral, synth-minted: new-synth })
    )
)

;; Liquidate an undercollateralized position
(define-public (liquidate-position (user principal))
    (let
        (
            (position (get-position user))
            (collateral (get collateral position))
            (synth-minted (get synth-minted position))
            (price (var-get carbon-price))
            (synth-balance (ft-get-balance synth-carbon tx-sender))
        )
        ;; Validate
        (asserts! (> synth-minted u0) err-position-not-found)
        (asserts! (> price u0) err-price-not-set)
        (asserts! (>= synth-balance synth-minted) err-insufficient-balance)

        ;; Check if position is undercollateralized
        (asserts! (not (is-above-liquidation-threshold collateral synth-minted price)) err-liquidation-not-allowed)

        ;; Burn liquidator's synth tokens
        (try! (ft-burn? synth-carbon synth-minted tx-sender))

        ;; Transfer collateral to liquidator
        (try! (as-contract (stx-transfer? collateral tx-sender tx-sender)))

        ;; Remove position
        (map-delete positions { user: user })

        ;; Update totals
        (var-set total-collateral (- (var-get total-collateral) collateral))
        (var-set total-synth-supply (- (var-get total-synth-supply) synth-minted))

        (ok { liquidated-collateral: collateral, burned-synth: synth-minted })
    )
)

;; Transfer synthetic carbon tokens
(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
    (begin
        (asserts! (is-eq tx-sender sender) err-owner-only)
        (try! (ft-transfer? synth-carbon amount sender recipient))
        (match memo to-print (print to-print) 0x)
        (ok true)
    )
)

;; read only functions

;; Get the current carbon price
(define-read-only (get-carbon-price)
    (ok (var-get carbon-price))
)

;; Get user's position
(define-read-only (get-position (user principal))
    (default-to
        { collateral: u0, synth-minted: u0 }
        (map-get? positions { user: user })
    )
)

;; Get user's collateralization ratio (as percentage)
(define-read-only (get-collateralization-ratio (user principal))
    (let
        (
            (position (get-position user))
            (collateral (get collateral position))
            (synth-minted (get synth-minted position))
            (price (var-get carbon-price))
        )
        (if (is-eq synth-minted u0)
            (ok u0)
            (ok (/ (* collateral ratio-precision) (* synth-minted price)))
        )
    )
)

;; Check if a position can be liquidated
(define-read-only (is-liquidatable (user principal))
    (let
        (
            (position (get-position user))
            (collateral (get collateral position))
            (synth-minted (get synth-minted position))
            (price (var-get carbon-price))
        )
        (if (is-eq synth-minted u0)
            (ok false)
            (ok (not (is-above-liquidation-threshold collateral synth-minted price)))
        )
    )
)

;; Get synthetic carbon token balance
(define-read-only (get-balance (account principal))
    (ok (ft-get-balance synth-carbon account))
)

;; Get total supply of synthetic tokens
(define-read-only (get-total-supply)
    (ok (var-get total-synth-supply))
)

;; Get total collateral in contract
(define-read-only (get-total-collateral)
    (ok (var-get total-collateral))
)

;; Get token metadata
(define-read-only (get-name)
    (ok "Synthetic Carbon Credit")
)

(define-read-only (get-symbol)
    (ok "SYNTH-CARBON")
)

(define-read-only (get-decimals)
    (ok u6)
)

;; private functions

;; Check if collateral is sufficient for the given synth amount
(define-private (is-sufficient-collateral (collateral uint) (synth-amount uint) (price uint))
    (>= (* collateral ratio-precision) (* (* synth-amount price) collateral-ratio))
)

;; Check if position is above liquidation threshold
(define-private (is-above-liquidation-threshold (collateral uint) (synth-amount uint) (price uint))
    (>= (* collateral ratio-precision) (* (* synth-amount price) liquidation-threshold))
)
