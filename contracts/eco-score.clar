;; Eco-Score NFT Contract
;; Immutable green rating system for companies and projects
;; Provides verifiable environmental impact scores as non-fungible tokens


;; Error constants
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-not-authorized (err u102))
(define-constant err-token-not-found (err u103))
(define-constant err-invalid-score (err u104))
(define-constant err-already-exists (err u105))
(define-constant err-invalid-address (err u106))
(define-constant err-frozen-score (err u107))

;; Token name and symbol
(define-constant token-name "Eco-Score NFT")
(define-constant token-symbol "ECO")

;; Data variables
(define-data-var contract-owner principal tx-sender)
(define-data-var last-token-id uint u0)
(define-data-var contract-uri (optional (string-utf8 256)) none)

;; Score categories and weights
(define-constant score-categories (list 
    "carbon-footprint"
    "renewable-energy" 
    "waste-management"
    "water-usage"
    "biodiversity"
    "supply-chain"
))

;; Data maps
(define-map token-count principal uint)
(define-map token-uri uint (optional (string-utf8 256)))
(define-map token-owner uint principal)
(define-map approved-operators principal bool)

(define-map eco-scores uint {
    company-name: (string-ascii 100),
    company-id: (string-ascii 50),
    overall-score: uint,
    carbon-footprint: uint,
    renewable-energy: uint,
    waste-management: uint,
    water-usage: uint,
    biodiversity: uint,
    supply-chain: uint,
    assessment-date: uint,
    assessor: principal,
    verification-status: (string-ascii 20),
    frozen: bool,
    metadata-hash: (string-ascii 64)
})

(define-map company-registry (string-ascii 50) {
    name: (string-ascii 100),
    industry: (string-ascii 50),
    founded-year: uint,
    headquarters: (string-ascii 100),
    website: (optional (string-ascii 100)),
    registration-date: uint,
    verified: bool
})

(define-map assessor-registry principal {
    name: (string-ascii 100),
    certification: (string-ascii 100),
    authorized: bool,
    assessment-count: uint,
    registration-date: uint
})

(define-map score-history uint (list 50 {
    score: uint,
    assessment-date: uint,
    assessor: principal,
    notes: (string-ascii 200)
}))

;; SIP-009 Implementation
(define-read-only (get-last-token-id)
    (ok (var-get last-token-id))
)

(define-read-only (get-token-uri (token-id uint))
    (ok (map-get? token-uri token-id))
)

(define-read-only (get-owner (token-id uint))
    (ok (map-get? token-owner token-id))
)

(define-public (transfer (token-id uint) (sender principal) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender sender) err-not-token-owner)
        (asserts! (is-some (map-get? token-owner token-id)) err-token-not-found)
        (asserts! (is-eq (unwrap-panic (map-get? token-owner token-id)) sender) err-not-token-owner)
        
        (try! (nft-transfer? eco-score-nft token-id sender recipient))
        (map-set token-owner token-id recipient)
        (ok true)
    )
)

;; NFT Definition
(define-non-fungible-token eco-score-nft uint)

;; Authorization functions
(define-read-only (is-owner)
    (is-eq tx-sender (var-get contract-owner))
)

(define-read-only (is-authorized-operator (operator principal))
    (default-to false (map-get? approved-operators operator))
)

;; Admin functions
(define-public (set-contract-owner (new-owner principal))
    (begin
        (asserts! (is-owner) err-owner-only)
        (var-set contract-owner new-owner)
        (ok true)
    )
)

(define-public (authorize-operator (operator principal))
    (begin
        (asserts! (is-owner) err-owner-only)
        (map-set approved-operators operator true)
        (ok true)
    )
)

(define-public (revoke-operator (operator principal))
    (begin
        (asserts! (is-owner) err-owner-only)
        (map-set approved-operators operator false)
        (ok true)
    )
)

;; Company registration
(define-public (register-company (company-id (string-ascii 50)) 
                               (name (string-ascii 100))
                               (industry (string-ascii 50))
                               (founded-year uint)
                               (headquarters (string-ascii 100))
                               (website (optional (string-ascii 100))))
    (begin
        (asserts! (or (is-owner) (is-authorized-operator tx-sender)) err-not-authorized)
        (asserts! (is-none (map-get? company-registry company-id)) err-already-exists)
        
        (map-set company-registry company-id {
            name: name,
            industry: industry,
            founded-year: founded-year,
            headquarters: headquarters,
            website: website,
            registration-date: stacks-block-height,
            verified: false
        })
        (ok true)
    )
)

(define-public (verify-company (company-id (string-ascii 50)))
    (begin
        (asserts! (is-owner) err-owner-only)
        (asserts! (is-some (map-get? company-registry company-id)) err-token-not-found)
        
        (map-set company-registry company-id 
            (merge (unwrap-panic (map-get? company-registry company-id))
                   {verified: true}))
        (ok true)
    )
)

;; Assessor management
(define-public (register-assessor (assessor principal)
                                 (name (string-ascii 100))
                                 (certification (string-ascii 100)))
    (begin
        (asserts! (is-owner) err-owner-only)
        
        (map-set assessor-registry assessor {
            name: name,
            certification: certification,
            authorized: true,
            assessment-count: u0,
            registration-date: stacks-block-height
        })
        (ok true)
    )
)

;; Main eco-score minting function
(define-public (mint-eco-score (recipient principal)
                              (company-name (string-ascii 100))
                              (company-id (string-ascii 50))
                              (overall-score uint)
                              (carbon-footprint uint)
                              (renewable-energy uint)
                              (waste-management uint)
                              (water-usage uint)
                              (biodiversity uint)
                              (supply-chain uint)
                              (metadata-hash (string-ascii 64))
                              (token-uri-val (optional (string-utf8 256))))
    (let (
        (token-id (+ (var-get last-token-id) u1))
    )
        (asserts! (or (is-owner) (is-authorized-assessor tx-sender)) err-not-authorized)
        (asserts! (is-some (map-get? company-registry company-id)) err-token-not-found)
        (asserts! (and (>= overall-score u0) (<= overall-score u100)) err-invalid-score)
        
        ;; Validate individual scores
        (asserts! (and (<= carbon-footprint u100) (<= renewable-energy u100)) err-invalid-score)
        (asserts! (and (<= waste-management u100) (<= water-usage u100)) err-invalid-score)
        (asserts! (and (<= biodiversity u100) (<= supply-chain u100)) err-invalid-score)
        
        (try! (nft-mint? eco-score-nft token-id recipient))
        
        (map-set token-owner token-id recipient)
        (map-set token-uri token-id token-uri-val)
        (map-set eco-scores token-id {
            company-name: company-name,
            company-id: company-id,
            overall-score: overall-score,
            carbon-footprint: carbon-footprint,
            renewable-energy: renewable-energy,
            waste-management: waste-management,
            water-usage: water-usage,
            biodiversity: biodiversity,
            supply-chain: supply-chain,
            assessment-date: stacks-block-height,
            assessor: tx-sender,
            verification-status: "pending",
            frozen: false,
            metadata-hash: metadata-hash
        })
        
        (var-set last-token-id token-id)
        (unwrap! (update-assessor-count tx-sender) err-not-authorized)
        (ok token-id)
    )
)

;; Score verification
(define-public (verify-score (token-id uint))
    (begin
        (asserts! (is-owner) err-owner-only)
        (asserts! (is-some (map-get? eco-scores token-id)) err-token-not-found)
        
        (map-set eco-scores token-id 
            (merge (unwrap-panic (map-get? eco-scores token-id))
                   {verification-status: "verified"}))
        (ok true)
    )
)

(define-public (freeze-score (token-id uint))
    (begin
        (asserts! (is-owner) err-owner-only)
        (asserts! (is-some (map-get? eco-scores token-id)) err-token-not-found)
        
        (map-set eco-scores token-id 
            (merge (unwrap-panic (map-get? eco-scores token-id))
                   {frozen: true}))
        (ok true)
    )
)

;; Helper functions
(define-read-only (is-authorized-assessor (assessor principal))
    (default-to false 
        (get authorized (map-get? assessor-registry assessor)))
)

(define-private (update-assessor-count (assessor principal))
    (let (
        (current-data (unwrap-panic (map-get? assessor-registry assessor)))
    )
        (map-set assessor-registry assessor 
            (merge current-data 
                   {assessment-count: (+ (get assessment-count current-data) u1)}))
        (ok true)
    )
)

;; Read-only functions
(define-read-only (get-eco-score (token-id uint))
    (map-get? eco-scores token-id)
)

(define-read-only (get-company-info (company-id (string-ascii 50)))
    (map-get? company-registry company-id)
)

(define-read-only (get-assessor-info (assessor principal))
    (map-get? assessor-registry assessor)
)

(define-read-only (get-contract-uri)
    (var-get contract-uri)
)

(define-read-only (get-contract-owner)
    (var-get contract-owner)
)

(define-read-only (calculate-weighted-score (carbon uint) (renewable uint) (waste uint) 
                                          (water uint) (bio uint) (supply uint))
    (/ (+ (* carbon u20) (* renewable u15) (* waste u15) 
          (* water u15) (* bio u15) (* supply u20)) u100)
)
