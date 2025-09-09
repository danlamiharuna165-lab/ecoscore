;; Registry Contract for Eco-Score NFT System
;; Manages company verification, assessor certification, and scoring standards

;; Error constants
(define-constant err-owner-only (err u200))
(define-constant err-not-authorized (err u201))
(define-constant err-not-found (err u202))
(define-constant err-already-exists (err u203))
(define-constant err-invalid-input (err u204))
(define-constant err-expired (err u205))

;; Contract constants
(define-data-var contract-owner principal tx-sender)
(define-data-var next-standard-id uint u1)

;; Industry standards and scoring frameworks
(define-map scoring-standards uint {
    name: (string-ascii 100),
    description: (string-ascii 500),
    version: (string-ascii 20),
    categories: (list 10 (string-ascii 50)),
    weights: (list 10 uint),
    min-score: uint,
    max-score: uint,
    created-date: uint,
    active: bool
})

;; Company verification registry
(define-map company-verifications (string-ascii 50) {
    verification-level: (string-ascii 20),
    verified-by: principal,
    verification-date: uint,
    expiry-date: uint,
    compliance-documents: (list 5 (string-ascii 100)),
    audit-history: (list 10 uint),
    risk-level: (string-ascii 20),
    notes: (string-ascii 300)
})

;; Assessor certification registry  
(define-map assessor-certifications principal {
    certification-level: (string-ascii 30),
    issuing-body: (string-ascii 100),
    certification-date: uint,
    expiry-date: uint,
    specializations: (list 5 (string-ascii 50)),
    assessment-limit: uint,
    current-assessments: uint,
    performance-score: uint,
    active: bool
})

;; Industry benchmarks
(define-map industry-benchmarks (string-ascii 50) {
    industry-name: (string-ascii 50),
    carbon-benchmark: uint,
    renewable-benchmark: uint,
    waste-benchmark: uint,
    water-benchmark: uint,
    biodiversity-benchmark: uint,
    supply-chain-benchmark: uint,
    sample-size: uint,
    last-updated: uint
})

;; Assessment quality metrics
(define-map assessment-quality uint {
    assessor: principal,
    company-id: (string-ascii 50),
    accuracy-score: uint,
    completeness-score: uint,
    timeliness-score: uint,
    peer-review-score: uint,
    overall-quality: uint,
    review-date: uint,
    reviewer: principal
})

;; Dispute tracking
(define-map dispute-records uint {
    token-id: uint,
    disputer: principal,
    dispute-reason: (string-ascii 200),
    dispute-date: uint,
    status: (string-ascii 20),
    resolution: (optional (string-ascii 300)),
    resolved-date: (optional uint),
    resolver: (optional principal)
})

;; Admin functions
(define-public (set-contract-owner (new-owner principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) err-owner-only)
        (var-set contract-owner new-owner)
        (ok true)
    )
)

(define-public (create-scoring-standard (name (string-ascii 100))
                                       (description (string-ascii 500))
                                       (version (string-ascii 20))
                                       (categories (list 10 (string-ascii 50)))
                                       (weights (list 10 uint))
                                       (min-score uint)
                                       (max-score uint))
    (let (
        (standard-id (var-get next-standard-id))
    )
        (asserts! (is-eq tx-sender (var-get contract-owner)) err-owner-only)
        (asserts! (> (len categories) u0) err-invalid-input)
        (asserts! (is-eq (len categories) (len weights)) err-invalid-input)
        
        (map-set scoring-standards standard-id {
            name: name,
            description: description,
            version: version,
            categories: categories,
            weights: weights,
            min-score: min-score,
            max-score: max-score,
            created-date: stacks-block-height,
            active: true
        })
        
        (var-set next-standard-id (+ standard-id u1))
        (ok standard-id)
    )
)

;; Company verification
(define-public (verify-company-advanced (company-id (string-ascii 50))
                                       (verification-level (string-ascii 20))
                                       (expiry-date uint)
                                       (compliance-documents (list 5 (string-ascii 100)))
                                       (risk-level (string-ascii 20))
                                       (notes (string-ascii 300)))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) err-owner-only)
        (asserts! (> expiry-date stacks-block-height) err-invalid-input)
        
        (map-set company-verifications company-id {
            verification-level: verification-level,
            verified-by: tx-sender,
            verification-date: stacks-block-height,
            expiry-date: expiry-date,
            compliance-documents: compliance-documents,
            audit-history: (list),
            risk-level: risk-level,
            notes: notes
        })
        (ok true)
    )
)

;; Assessor certification
(define-public (certify-assessor (assessor principal)
                                (certification-level (string-ascii 30))
                                (issuing-body (string-ascii 100))
                                (expiry-date uint)
                                (specializations (list 5 (string-ascii 50)))
                                (assessment-limit uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) err-owner-only)
        (asserts! (> expiry-date stacks-block-height) err-invalid-input)
        (asserts! (> assessment-limit u0) err-invalid-input)
        
        (map-set assessor-certifications assessor {
            certification-level: certification-level,
            issuing-body: issuing-body,
            certification-date: stacks-block-height,
            expiry-date: expiry-date,
            specializations: specializations,
            assessment-limit: assessment-limit,
            current-assessments: u0,
            performance-score: u75,
            active: true
        })
        (ok true)
    )
)

;; Industry benchmarks
(define-public (set-industry-benchmark (industry (string-ascii 50))
                                      (carbon-benchmark uint)
                                      (renewable-benchmark uint)
                                      (waste-benchmark uint)
                                      (water-benchmark uint)
                                      (biodiversity-benchmark uint)
                                      (supply-chain-benchmark uint)
                                      (sample-size uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) err-owner-only)
        
        (map-set industry-benchmarks industry {
            industry-name: industry,
            carbon-benchmark: carbon-benchmark,
            renewable-benchmark: renewable-benchmark,
            waste-benchmark: waste-benchmark,
            water-benchmark: water-benchmark,
            biodiversity-benchmark: biodiversity-benchmark,
            supply-chain-benchmark: supply-chain-benchmark,
            sample-size: sample-size,
            last-updated: stacks-block-height
        })
        (ok true)
    )
)

;; Assessment quality tracking
(define-public (record-assessment-quality (quality-id uint)
                                         (assessor principal)
                                         (company-id (string-ascii 50))
                                         (accuracy-score uint)
                                         (completeness-score uint)
                                         (timeliness-score uint)
                                         (peer-review-score uint))
    (let (
        (overall-quality (/ (+ accuracy-score completeness-score timeliness-score peer-review-score) u4))
    )
        (asserts! (is-eq tx-sender (var-get contract-owner)) err-owner-only)
        (asserts! (<= accuracy-score u100) err-invalid-input)
        (asserts! (<= completeness-score u100) err-invalid-input)
        
        (map-set assessment-quality quality-id {
            assessor: assessor,
            company-id: company-id,
            accuracy-score: accuracy-score,
            completeness-score: completeness-score,
            timeliness-score: timeliness-score,
            peer-review-score: peer-review-score,
            overall-quality: overall-quality,
            review-date: stacks-block-height,
            reviewer: tx-sender
        })
        
        (unwrap! (update-assessor-performance assessor overall-quality) err-invalid-input)
        (ok true)
    )
)

;; Private helper functions
(define-private (update-assessor-performance (assessor principal) (new-score uint))
    (let (
        (current-cert (unwrap-panic (map-get? assessor-certifications assessor)))
        (current-perf (get performance-score current-cert))
        (updated-perf (/ (+ current-perf new-score) u2))
    )
        (map-set assessor-certifications assessor 
            (merge current-cert {performance-score: updated-perf}))
        (ok true)
    )
)

;; Read-only functions
(define-read-only (get-scoring-standard (standard-id uint))
    (map-get? scoring-standards standard-id)
)

(define-read-only (get-company-verification (company-id (string-ascii 50)))
    (map-get? company-verifications company-id)
)

(define-read-only (get-assessor-certification (assessor principal))
    (map-get? assessor-certifications assessor)
)

(define-read-only (get-industry-benchmark (industry (string-ascii 50)))
    (map-get? industry-benchmarks industry)
)

(define-read-only (get-assessment-quality (quality-id uint))
    (map-get? assessment-quality quality-id)
)

(define-read-only (is-company-verified (company-id (string-ascii 50)))
    (let (
        (verification (map-get? company-verifications company-id))
    )
        (if (is-some verification)
            (> (get expiry-date (unwrap-panic verification)) stacks-block-height)
            false
        )
    )
)

(define-read-only (is-assessor-certified (assessor principal))
    (let (
        (certification (map-get? assessor-certifications assessor))
    )
        (if (is-some certification)
            (let (
                (cert-data (unwrap-panic certification))
            )
                (and (get active cert-data)
                     (> (get expiry-date cert-data) stacks-block-height)
                     (< (get current-assessments cert-data) (get assessment-limit cert-data)))
            )
            false
        )
    )
)

(define-read-only (get-contract-owner)
    (var-get contract-owner)
)

(define-read-only (get-next-standard-id)
    (var-get next-standard-id)
)

;; Validation functions
(define-read-only (validate-score-against-benchmark (company-id (string-ascii 50))
                                                   (industry (string-ascii 50))
                                                   (carbon uint) (renewable uint)
                                                   (waste uint) (water uint)
                                                   (biodiversity uint) (supply-chain uint))
    (let (
        (benchmark (map-get? industry-benchmarks industry))
    )
        (if (is-some benchmark)
            (let (
                (bench-data (unwrap-panic benchmark))
                (carbon-pass (>= carbon (get carbon-benchmark bench-data)))
                (renewable-pass (>= renewable (get renewable-benchmark bench-data)))
                (waste-pass (>= waste (get waste-benchmark bench-data)))
                (water-pass (>= water (get water-benchmark bench-data)))
                (bio-pass (>= biodiversity (get biodiversity-benchmark bench-data)))
                (supply-pass (>= supply-chain (get supply-chain-benchmark bench-data)))
            )
                {
                    carbon-meets-benchmark: carbon-pass,
                    renewable-meets-benchmark: renewable-pass,
                    waste-meets-benchmark: waste-pass,
                    water-meets-benchmark: water-pass,
                    biodiversity-meets-benchmark: bio-pass,
                    supply-chain-meets-benchmark: supply-pass,
                    overall-compliance: (and carbon-pass renewable-pass waste-pass 
                                           water-pass bio-pass supply-pass)
                }
            )
            {
                carbon-meets-benchmark: true,
                renewable-meets-benchmark: true,
                waste-meets-benchmark: true,
                water-meets-benchmark: true,
                biodiversity-meets-benchmark: true,
                supply-chain-meets-benchmark: true,
                overall-compliance: true
            }
        )
    )
)
