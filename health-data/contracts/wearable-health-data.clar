;; Wearable Health Data Monetization Platform
;; Enables users to sell health data to researchers while maintaining privacy and control

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-price (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-expired (err u106))
(define-constant err-already-purchased (err u107))
(define-constant err-invalid-rating (err u108))
(define-constant err-invalid-input (err u109))

;; Data Variables
(define-data-var platform-fee-percentage uint u5) ;; 5% platform fee
(define-data-var total-data-listings uint u0)
(define-data-var total-purchases uint u0)

;; Data Maps
(define-map data-listings
    uint
    {
        owner: principal,
        data-type: (string-ascii 50),
        description: (string-utf8 256),
        price: uint,
        duration-days: uint,
        created-at: uint,
        is-active: bool,
        total-sales: uint,
        rating-sum: uint,
        rating-count: uint
    }
)

(define-map user-profiles
    principal
    {
        total-earnings: uint,
        total-spent: uint,
        listings-count: uint,
        purchases-count: uint,
        reputation-score: uint
    }
)

(define-map data-purchases
    {buyer: principal, listing-id: uint}
    {
        purchase-date: uint,
        expiry-date: uint,
        price-paid: uint,
        has-rated: bool
    }
)

(define-map researcher-registrations
    principal
    {
        organization: (string-utf8 100),
        verified: bool,
        registration-date: uint
    }
)

;; Private Functions
(define-private (calculate-platform-fee (amount uint))
    (/ (* amount (var-get platform-fee-percentage)) u100)
)

(define-private (calculate-seller-amount (amount uint))
    (- amount (calculate-platform-fee amount))
)

(define-private (is-valid-string-ascii (input (string-ascii 50)))
    (> (len input) u0)
)

(define-private (is-valid-string-utf8-100 (input (string-utf8 100)))
    (> (len input) u0)
)

(define-private (is-valid-string-utf8-256 (input (string-utf8 256)))
    (> (len input) u0)
)

;; Read-Only Functions
(define-read-only (get-data-listing (listing-id uint))
    (map-get? data-listings listing-id)
)

(define-read-only (get-user-profile (user principal))
    (default-to 
        {total-earnings: u0, total-spent: u0, listings-count: u0, 
         purchases-count: u0, reputation-score: u0}
        (map-get? user-profiles user)
    )
)

(define-read-only (get-purchase-info (buyer principal) (listing-id uint))
    (map-get? data-purchases {buyer: buyer, listing-id: listing-id})
)

(define-read-only (get-researcher-info (researcher principal))
    (map-get? researcher-registrations researcher)
)

(define-read-only (has-active-access (buyer principal) (listing-id uint))
    (match (map-get? data-purchases {buyer: buyer, listing-id: listing-id})
        purchase (> (get expiry-date purchase) block-height)
        false
    )
)

(define-read-only (get-listing-rating (listing-id uint))
    (match (map-get? data-listings listing-id)
        listing (if (> (get rating-count listing) u0)
                    (some (/ (get rating-sum listing) (get rating-count listing)))
                    none)
        none
    )
)

(define-read-only (get-platform-stats)
    {
        total-listings: (var-get total-data-listings),
        total-purchases: (var-get total-purchases),
        platform-fee: (var-get platform-fee-percentage)
    }
)

;; Public Functions
(define-public (register-researcher (org (string-utf8 100)))
    (let (
        (researcher tx-sender)
        (validated-org org)
    )
        (asserts! (is-valid-string-utf8-100 validated-org) err-invalid-input)
        (asserts! (is-none (map-get? researcher-registrations researcher)) err-already-exists)
        (ok (map-set researcher-registrations researcher
            {
                organization: validated-org,
                verified: false,
                registration-date: block-height
            }
        ))
    )
)

(define-public (verify-researcher (researcher principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-some (map-get? researcher-registrations researcher)) err-not-found)
        (ok (map-set researcher-registrations researcher
            (merge (unwrap-panic (map-get? researcher-registrations researcher))
                   {verified: true})
        ))
    )
)

(define-public (create-data-listing 
    (dtype (string-ascii 50))
    (desc (string-utf8 256))
    (price uint)
    (duration uint))
    (let (
        (listing-id (+ (var-get total-data-listings) u1))
        (owner tx-sender)
        (validated-dtype dtype)
        (validated-desc desc)
        (validated-duration duration)
    )
        (asserts! (is-valid-string-ascii validated-dtype) err-invalid-input)
        (asserts! (is-valid-string-utf8-256 validated-desc) err-invalid-input)
        (asserts! (> price u0) err-invalid-price)
        (asserts! (> validated-duration u0) err-invalid-input)
        (asserts! (<= validated-duration u3650) err-invalid-input) ;; Max 10 years
        (map-set data-listings listing-id
            {
                owner: owner,
                data-type: validated-dtype,
                description: validated-desc,
                price: price,
                duration-days: validated-duration,
                created-at: block-height,
                is-active: true,
                total-sales: u0,
                rating-sum: u0,
                rating-count: u0
            }
        )
        (map-set user-profiles owner
            (merge (get-user-profile owner)
                   {listings-count: (+ (get listings-count (get-user-profile owner)) u1)})
        )
        (var-set total-data-listings listing-id)
        (ok listing-id)
    )
)

(define-public (purchase-data-access (listing-id uint))
    (let (
        (listing (unwrap! (map-get? data-listings listing-id) err-not-found))
        (buyer tx-sender)
        (price (get price listing))
        (seller (get owner listing))
        (platform-fee (calculate-platform-fee price))
        (seller-amount (calculate-seller-amount price))
        (expiry-height (+ block-height (* (get duration-days listing) u144)))
    )
        (asserts! (get is-active listing) err-not-found)
        (asserts! (not (has-active-access buyer listing-id)) err-already-purchased)
        (try! (stx-transfer? platform-fee buyer contract-owner))
        (try! (stx-transfer? seller-amount buyer seller))
        (map-set data-purchases {buyer: buyer, listing-id: listing-id}
            {
                purchase-date: block-height,
                expiry-date: expiry-height,
                price-paid: price,
                has-rated: false
            }
        )
        (map-set data-listings listing-id
            (merge listing {total-sales: (+ (get total-sales listing) u1)})
        )
        (map-set user-profiles seller
            (merge (get-user-profile seller)
                   {total-earnings: (+ (get total-earnings (get-user-profile seller)) seller-amount)})
        )
        (map-set user-profiles buyer
            (merge (get-user-profile buyer)
                   {total-spent: (+ (get total-spent (get-user-profile buyer)) price),
                    purchases-count: (+ (get purchases-count (get-user-profile buyer)) u1)})
        )
        (var-set total-purchases (+ (var-get total-purchases) u1))
        (ok true)
    )
)

(define-public (rate-data-listing (lid uint) (rating uint))
    (let (
        (buyer tx-sender)
        (validated-lid lid)
        (validated-rating rating)
        (listing (unwrap! (map-get? data-listings validated-lid) err-not-found))
        (purchase (unwrap! (map-get? data-purchases {buyer: buyer, listing-id: validated-lid}) err-unauthorized))
    )
        (asserts! (<= validated-rating u5) err-invalid-rating)
        (asserts! (>= validated-rating u1) err-invalid-rating)
        (asserts! (not (get has-rated purchase)) err-already-exists)
        (map-set data-purchases {buyer: buyer, listing-id: validated-lid}
            (merge purchase {has-rated: true})
        )
        (ok (map-set data-listings validated-lid
            (merge listing {
                rating-sum: (+ (get rating-sum listing) validated-rating),
                rating-count: (+ (get rating-count listing) u1)
            })
        ))
    )
)

(define-public (toggle-listing-status (listing-id uint))
    (let ((listing (unwrap! (map-get? data-listings listing-id) err-not-found)))
        (asserts! (is-eq tx-sender (get owner listing)) err-unauthorized)
        (ok (map-set data-listings listing-id
            (merge listing {is-active: (not (get is-active listing))})
        ))
    )
)

(define-public (update-listing-price (listing-id uint) (new-price uint))
    (let ((listing (unwrap! (map-get? data-listings listing-id) err-not-found)))
        (asserts! (is-eq tx-sender (get owner listing)) err-unauthorized)
        (asserts! (> new-price u0) err-invalid-price)
        (ok (map-set data-listings listing-id
            (merge listing {price: new-price})
        ))
    )
)

(define-public (set-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee u20) err-invalid-price)
        (ok (var-set platform-fee-percentage new-fee))
    )
)

(define-public (withdraw-earnings (amount uint))
    (let ((user-profile (get-user-profile tx-sender)))
        (asserts! (>= (get total-earnings user-profile) amount) err-insufficient-funds)
        (try! (as-contract (stx-transfer? amount tx-sender (as-contract tx-sender))))
        (ok true)
    )
)