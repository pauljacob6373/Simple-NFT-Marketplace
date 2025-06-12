(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-listing-not-found (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-token-not-found (err u104))
(define-constant err-cannot-buy-own-token (err u105))
(define-constant err-token-already-listed (err u106))
(define-constant err-invalid-price (err u107))

(define-non-fungible-token simple-nft uint)

(define-data-var token-id-nonce uint u1)
(define-data-var marketplace-fee uint u250)

(define-map token-listings
  uint
  {
    seller: principal,
    price: uint,
    listed: bool
  }
)

(define-map token-owners
  uint
  principal
)

(define-read-only (get-owner (token-id uint))
  (ok (nft-get-owner? simple-nft token-id))
)

(define-read-only (get-last-token-id)
  (ok (- (var-get token-id-nonce) u1))
)

(define-read-only (get-token-uri (token-id uint))
  (ok none)
)

(define-read-only (get-listing (token-id uint))
  (map-get? token-listings token-id)
)

(define-read-only (get-marketplace-fee)
  (ok (var-get marketplace-fee))
)

(define-public (mint-nft (recipient principal))
  (let
    (
      (token-id (var-get token-id-nonce))
    )
    (try! (nft-mint? simple-nft token-id recipient))
    (map-set token-owners token-id recipient)
    (var-set token-id-nonce (+ token-id u1))
    (ok token-id)
  )
)

(define-public (transfer (token-id uint) (sender principal) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender sender) err-not-token-owner)
    (asserts! (is-eq (some sender) (nft-get-owner? simple-nft token-id)) err-not-token-owner)
    (try! (nft-transfer? simple-nft token-id sender recipient))
    (map-set token-owners token-id recipient)
    (map-delete token-listings token-id)
    (ok true)
  )
)

(define-public (list-nft (token-id uint) (price uint))
  (let
    (
      (token-owner (unwrap! (nft-get-owner? simple-nft token-id) err-token-not-found))
    )
    (asserts! (is-eq tx-sender token-owner) err-not-token-owner)
    (asserts! (> price u0) err-invalid-price)
    (asserts! (is-none (get-listing token-id)) err-token-already-listed)
    (map-set token-listings token-id {
      seller: tx-sender,
      price: price,
      listed: true
    })
    (ok true)
  )
)

(define-public (unlist-nft (token-id uint))
  (let
    (
      (listing (unwrap! (get-listing token-id) err-listing-not-found))
      (token-owner (unwrap! (nft-get-owner? simple-nft token-id) err-token-not-found))
    )
    (asserts! (is-eq tx-sender token-owner) err-not-token-owner)
    (asserts! (is-eq tx-sender (get seller listing)) err-not-token-owner)
    (map-delete token-listings token-id)
    (ok true)
  )
)

(define-public (buy-nft (token-id uint))
  (let
    (
      (listing (unwrap! (get-listing token-id) err-listing-not-found))
      (price (get price listing))
      (seller (get seller listing))
      (fee (/ (* price (var-get marketplace-fee)) u10000))
      (seller-amount (- price fee))
    )
    (asserts! (not (is-eq tx-sender seller)) err-cannot-buy-own-token)
    (try! (stx-transfer? price tx-sender (as-contract tx-sender)))
    (try! (as-contract (stx-transfer? seller-amount tx-sender seller)))
    (try! (nft-transfer? simple-nft token-id seller tx-sender))
    (map-set token-owners token-id tx-sender)
    (map-delete token-listings token-id)
    (ok true)
  )
)

(define-public (update-listing-price (token-id uint) (new-price uint))
  (let
    (
      (listing (unwrap! (get-listing token-id) err-listing-not-found))
      (token-owner (unwrap! (nft-get-owner? simple-nft token-id) err-token-not-found))
    )
    (asserts! (is-eq tx-sender token-owner) err-not-token-owner)
    (asserts! (is-eq tx-sender (get seller listing)) err-not-token-owner)
    (asserts! (> new-price u0) err-invalid-price)
    (map-set token-listings token-id {
      seller: tx-sender,
      price: new-price,
      listed: true
    })
    (ok true)
  )
)

(define-public (set-marketplace-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set marketplace-fee new-fee)
    (ok true)
  )
)

(define-public (withdraw-fees)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (try! (as-contract (stx-transfer? (stx-get-balance tx-sender) tx-sender contract-owner)))
    (ok true)
  )
)

(define-read-only (get-balance)
  (stx-get-balance (as-contract tx-sender))
)

(define-read-only (get-all-listings)
  (ok "Use get-listing for individual token lookups")
)

(define-public (batch-mint (recipients (list 10 principal)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map mint-nft-internal recipients))
  )
)

(define-private (mint-nft-internal (recipient principal))
  (let
    (
      (token-id (var-get token-id-nonce))
    )
    (unwrap-panic (nft-mint? simple-nft token-id recipient))
    (map-set token-owners token-id recipient)
    (var-set token-id-nonce (+ token-id u1))
    token-id
  )
)

(define-read-only (get-listings-by-seller (seller principal))
  (ok "Individual listing lookups only")
)

(define-public (emergency-unlist (token-id uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-delete token-listings token-id)
    (ok true)
  )
)