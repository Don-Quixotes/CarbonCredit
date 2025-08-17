
;; title: CarbonCredit
;; version: 1.0.0
;; summary: Synthetic Carbon Credit and ESG Assets Contract
;; description: A smart contract for creating synthetic exposure to carbon credits and ESG instruments

;; traits
(define-trait sip-010-trait
  (
    (transfer (uint principal principal (optional (buff 34))) (response bool uint))
    (get-name () (response (string-ascii 32) uint))
    (get-symbol () (response (string-ascii 32) uint))
    (get-decimals () (response uint uint))
    (get-balance (principal) (response uint uint))
    (get-total-supply () (response uint uint))
    (get-token-uri () (response (optional (string-utf8 256)) uint))
  )
)

;; token definitions
(define-fungible-token carbon-credit)

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-TOKEN-OWNER (err u101))
(define-constant ERR-INSUFFICIENT-BALANCE (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-ASSET-NOT-FOUND (err u104))
(define-constant ERR-ASSET-ALREADY-EXISTS (err u105))
(define-constant ERR-ORACLE-NOT-AUTHORIZED (err u106))
(define-constant ERR-INVALID-PRICE (err u107))
(define-constant ERR-COLLATERAL-INSUFFICIENT (err u108))

;; Token metadata
(define-constant TOKEN-NAME "Carbon Credit Synthetic")
(define-constant TOKEN-SYMBOL "CCS")
(define-constant TOKEN-DECIMALS u6)
(define-constant TOKEN-URI "https://carboncredit.protocol/metadata")

;; Collateralization ratio (150% = 15000 basis points)
(define-constant MIN-COLLATERAL-RATIO u15000)
(define-constant LIQUIDATION-THRESHOLD u12000)

;; data vars
(define-data-var contract-owner principal CONTRACT-OWNER)
(define-data-var total-supply uint u0)
(define-data-var emergency-shutdown bool false)
(define-data-var minting-fee uint u100) ;; 1% fee in basis points

;; data maps
;; Asset registry for different carbon credit and ESG instruments
(define-map assets
  { asset-id: uint }
  {
    name: (string-ascii 64),
    symbol: (string-ascii 16),
    price: uint, ;; Price in micro-STX
    last-updated: uint,
    is-active: bool,
    asset-type: (string-ascii 32) ;; "carbon-credit", "esg-bond", "green-energy", etc.
  }
)

;; User positions for synthetic assets
(define-map positions
  { user: principal, asset-id: uint }
  {
    synthetic-amount: uint,
    collateral-amount: uint,
    created-at: uint
  }
)

;; Authorized oracles for price feeds
(define-map authorized-oracles principal bool)

;; Asset counter
(define-data-var next-asset-id uint u1)

;; public functions

;; SIP-010 compliance functions
(define-public (transfer (amount uint) (from principal) (to principal) (memo (optional (buff 34))))
  (begin
    (asserts! (is-eq from tx-sender) ERR-NOT-TOKEN-OWNER)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (ft-transfer? carbon-credit amount from to)
  )
)

(define-public (get-name)
  (ok TOKEN-NAME)
)

(define-public (get-symbol)
  (ok TOKEN-SYMBOL)
)

(define-public (get-decimals)
  (ok TOKEN-DECIMALS)
)

(define-public (get-balance (user principal))
  (ok (ft-get-balance carbon-credit user))
)

(define-public (get-total-supply)
  (ok (var-get total-supply))
)

(define-public (get-token-uri)
  (ok (some TOKEN-URI))
)

;; Asset management functions
(define-public (add-asset (name (string-ascii 64)) (symbol (string-ascii 16)) (initial-price uint) (asset-type (string-ascii 32)))
  (let
    (
      (asset-id (var-get next-asset-id))
    )
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-OWNER-ONLY)
    (asserts! (> initial-price u0) ERR-INVALID-PRICE)
    (asserts! (is-none (map-get? assets { asset-id: asset-id })) ERR-ASSET-ALREADY-EXISTS)
    
    (map-set assets
      { asset-id: asset-id }
      {
        name: name,
        symbol: symbol,
        price: initial-price,
        last-updated: block-height,
        is-active: true,
        asset-type: asset-type
      }
    )
    (var-set next-asset-id (+ asset-id u1))
    (ok asset-id)
  )
)

;; Oracle price update function
(define-public (update-asset-price (asset-id uint) (new-price uint))
  (let
    (
      (asset (unwrap! (map-get? assets { asset-id: asset-id }) ERR-ASSET-NOT-FOUND))
    )
    (asserts! (default-to false (map-get? authorized-oracles tx-sender)) ERR-ORACLE-NOT-AUTHORIZED)
    (asserts! (> new-price u0) ERR-INVALID-PRICE)
    (asserts! (get is-active asset) ERR-ASSET-NOT-FOUND)
    
    (map-set assets
      { asset-id: asset-id }
      (merge asset { price: new-price, last-updated: block-height })
    )
    (ok true)
  )
)

;; Mint synthetic carbon credits
(define-public (mint-synthetic (asset-id uint) (synthetic-amount uint) (collateral-stx uint))
  (let
    (
      (asset (unwrap! (map-get? assets { asset-id: asset-id }) ERR-ASSET-NOT-FOUND))
      (required-collateral (calculate-required-collateral asset-id synthetic-amount))
      (fee-amount (/ (* collateral-stx (var-get minting-fee)) u10000))
      (position (default-to 
        { synthetic-amount: u0, collateral-amount: u0, created-at: u0 }
        (map-get? positions { user: tx-sender, asset-id: asset-id })
      ))
    )
    (asserts! (not (var-get emergency-shutdown)) ERR-OWNER-ONLY)
    (asserts! (get is-active asset) ERR-ASSET-NOT-FOUND)
    (asserts! (>= collateral-stx required-collateral) ERR-COLLATERAL-INSUFFICIENT)
    (asserts! (> synthetic-amount u0) ERR-INVALID-AMOUNT)
    
    ;; Transfer STX collateral and fee to contract
    (try! (stx-transfer? collateral-stx tx-sender (as-contract tx-sender)))
    (try! (stx-transfer? fee-amount tx-sender (var-get contract-owner)))
    
    ;; Mint synthetic tokens
    (try! (ft-mint? carbon-credit synthetic-amount tx-sender))
    
    ;; Update position
    (map-set positions
      { user: tx-sender, asset-id: asset-id }
      {
        synthetic-amount: (+ (get synthetic-amount position) synthetic-amount),
        collateral-amount: (+ (get collateral-amount position) collateral-stx),
        created-at: (if (is-eq (get created-at position) u0) block-height (get created-at position))
      }
    )
    
    (var-set total-supply (+ (var-get total-supply) synthetic-amount))
    (ok true)
  )
)

;; Burn synthetic tokens and retrieve collateral
(define-public (burn-synthetic (asset-id uint) (synthetic-amount uint))
  (let
    (
      (asset (unwrap! (map-get? assets { asset-id: asset-id }) ERR-ASSET-NOT-FOUND))
      (position (unwrap! (map-get? positions { user: tx-sender, asset-id: asset-id }) ERR-NOT-TOKEN-OWNER))
      (collateral-to-return (/ (* (get collateral-amount position) synthetic-amount) (get synthetic-amount position)))
    )
    (asserts! (>= (get synthetic-amount position) synthetic-amount) ERR-INSUFFICIENT-BALANCE)
    (asserts! (>= (ft-get-balance carbon-credit tx-sender) synthetic-amount) ERR-INSUFFICIENT-BALANCE)
    
    ;; Burn synthetic tokens
    (try! (ft-burn? carbon-credit synthetic-amount tx-sender))
    
    ;; Return collateral
    (try! (as-contract (stx-transfer? collateral-to-return tx-sender tx-sender)))
    
    ;; Update position
    (if (is-eq synthetic-amount (get synthetic-amount position))
      ;; Remove position if fully burned
      (map-delete positions { user: tx-sender, asset-id: asset-id })
      ;; Update position
      (map-set positions
        { user: tx-sender, asset-id: asset-id }
        (merge position
          {
            synthetic-amount: (- (get synthetic-amount position) synthetic-amount),
            collateral-amount: (- (get collateral-amount position) collateral-to-return)
          }
        )
      )
    )
    
    (var-set total-supply (- (var-get total-supply) synthetic-amount))
    (ok collateral-to-return)
  )
)

;; Owner functions
(define-public (authorize-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-OWNER-ONLY)
    (map-set authorized-oracles oracle true)
    (ok true)
  )
)

(define-public (revoke-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-OWNER-ONLY)
    (map-delete authorized-oracles oracle)
    (ok true)
  )
)

(define-public (set-emergency-shutdown (shutdown bool))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-OWNER-ONLY)
    (var-set emergency-shutdown shutdown)
    (ok true)
  )
)

(define-public (set-minting-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-OWNER-ONLY)
    (asserts! (<= new-fee u1000) ERR-INVALID-AMOUNT) ;; Max 10% fee
    (var-set minting-fee new-fee)
    (ok true)
  )
)

;; read only functions
(define-read-only (get-asset (asset-id uint))
  (map-get? assets { asset-id: asset-id })
)

(define-read-only (get-position (user principal) (asset-id uint))
  (map-get? positions { user: user, asset-id: asset-id })
)

(define-read-only (is-oracle-authorized (oracle principal))
  (default-to false (map-get? authorized-oracles oracle))
)

(define-read-only (calculate-required-collateral (asset-id uint) (synthetic-amount uint))
  (let
    (
      (asset (unwrap! (map-get? assets { asset-id: asset-id }) u0))
      (asset-value (* synthetic-amount (get price asset)))
    )
    (/ (* asset-value MIN-COLLATERAL-RATIO) u10000)
  )
)

(define-read-only (get-collateral-ratio (user principal) (asset-id uint))
  (let
    (
      (position (unwrap! (map-get? positions { user: user, asset-id: asset-id }) u0))
      (asset (unwrap! (map-get? assets { asset-id: asset-id }) u0))
      (synthetic-value (* (get synthetic-amount position) (get price asset)))
    )
    (if (is-eq synthetic-value u0)
      u0
      (/ (* (get collateral-amount position) u10000) synthetic-value)
    )
  )
)

(define-read-only (is-position-liquidatable (user principal) (asset-id uint))
  (let
    (
      (ratio (get-collateral-ratio user asset-id))
    )
    (and (> ratio u0) (< ratio LIQUIDATION-THRESHOLD))
  )
)

(define-read-only (get-contract-owner)
  (var-get contract-owner)
)

(define-read-only (get-minting-fee)
  (var-get minting-fee)
)

;; private functions
;; No private functions needed for this contract

;; Initialize contract with some default carbon credit assets
(map-set assets 
  { asset-id: u0 }
  {
    name: "Verified Carbon Standard",
    symbol: "VCS",
    price: u1000000, ;; 1 STX per credit
    last-updated: block-height,
    is-active: true,
    asset-type: "carbon-credit"
  }
)

(var-set next-asset-id u1)
