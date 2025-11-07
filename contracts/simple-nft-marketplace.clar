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

(define-map token-uris
  uint
  (string-utf8 256)
)

(define-read-only (get-owner (token-id uint))
  (ok (nft-get-owner? simple-nft token-id))
)

(define-read-only (get-last-token-id)
  (ok (- (var-get token-id-nonce) u1))
)

(define-read-only (get-token-uri (token-id uint))
  (ok (map-get? token-uris token-id))
)

(define-public (set-token-uri (token-id uint) (uri (string-utf8 256)))
  (let
    (
      (token-owner (unwrap! (nft-get-owner? simple-nft token-id) err-token-not-found))
    )
    (asserts! (is-eq tx-sender token-owner) err-not-token-owner)
    (map-set token-uris token-id uri)
    (ok true)
  )
)

(define-public (clear-token-uri (token-id uint))
  (let
    (
      (token-owner (unwrap! (nft-get-owner? simple-nft token-id) err-token-not-found))
    )
    (asserts! (is-eq tx-sender token-owner) err-not-token-owner)
    (map-delete token-uris token-id)
    (ok true)
  )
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



(define-constant err-invalid-royalty (err u201))
(define-constant err-offer-not-found (err u202))
(define-constant err-insufficient-payment (err u203))
(define-constant err-transfer-failed (err u204))
(define-constant err-offer-expired (err u205))
(define-constant err-invalid-offer-amount (err u206))
(define-constant err-offer-already-exists (err u207))
(define-constant err-cannot-offer-on-own-token (err u208))
(define-constant err-auction-not-found (err u209))
(define-constant err-auction-ended (err u210))
(define-constant err-auction-not-ended (err u211))
(define-constant err-bid-too-low (err u212))
(define-constant err-cannot-bid-on-own-auction (err u213))
(define-constant err-auction-already-exists (err u214))
(define-constant err-invalid-duration (err u215))
(define-constant err-bundle-not-found (err u216))
(define-constant err-bundle-already-exists (err u217))
(define-constant err-invalid-bundle (err u218))
(define-constant err-token-in-bundle (err u219))
(define-constant err-bundle-limit-exceeded (err u220))

(define-data-var max-royalty-rate uint u1000)
(define-data-var bundle-id-nonce uint u1)

(define-map token-royalties
  uint
  {
    creator: principal,
    royalty-rate: uint
  }
)

(define-map creator-earnings
  principal
  uint
)

(define-map token-offers
  {token-id: uint, offerer: principal}
  {
    amount: uint,
    expiry: uint
  }
)

(define-map token-auctions
  uint
  {
    seller: principal,
    reserve-price: uint,
    end-height: uint,
    highest-bid: uint,
    highest-bidder: (optional principal)
  }
)

(define-map auction-bids
  {token-id: uint, bidder: principal}
  uint
)

(define-map token-bundles
  uint
  {
    seller: principal,
    price: uint,
    token-ids: (list 10 uint),
    active: bool
  }
)

(define-read-only (get-token-royalty (token-id uint))
  (map-get? token-royalties token-id)
)

(define-read-only (get-creator-earnings (creator principal))
  (default-to u0 (map-get? creator-earnings creator))
)

(define-read-only (calculate-royalty (sale-price uint) (royalty-rate uint))
  (/ (* sale-price royalty-rate) u10000)
)

(define-read-only (get-max-royalty-rate)
  (var-get max-royalty-rate)
)

(define-public (register-token-royalty (token-id uint) (creator principal) (royalty-rate uint))
  (begin
    (asserts! (<= royalty-rate (var-get max-royalty-rate)) err-invalid-royalty)
    (asserts! (is-none (map-get? token-royalties token-id)) err-token-not-found)
    (map-set token-royalties token-id {
      creator: creator,
      royalty-rate: royalty-rate
    })
    (ok true)
  )
)

(define-public (process-royalty-payment (token-id uint) (sale-price uint) (buyer principal))
  (match (map-get? token-royalties token-id)
    royalty-info
    (let
      (
        (creator (get creator royalty-info))
        (royalty-rate (get royalty-rate royalty-info))
        (royalty-amount (calculate-royalty sale-price royalty-rate))
      )
      (if (> royalty-amount u0)
        (begin
          (try! (stx-transfer? royalty-amount buyer creator))
          (map-set creator-earnings creator 
            (+ (get-creator-earnings creator) royalty-amount))
          (ok royalty-amount)
        )
        (ok u0)
      )
    )
    (ok u0)
  )
)

(define-public (batch-register-royalties (registrations (list 20 {token-id: uint, creator: principal, royalty-rate: uint})))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map register-royalty-internal registrations))
  )
)

(define-private (register-royalty-internal (registration {token-id: uint, creator: principal, royalty-rate: uint}))
  (let
    (
      (token-id (get token-id registration))
      (creator (get creator registration))
      (royalty-rate (get royalty-rate registration))
    )
    (if (and 
          (<= royalty-rate (var-get max-royalty-rate))
          (is-none (map-get? token-royalties token-id)))
      (begin
        (map-set token-royalties token-id {
          creator: creator,
          royalty-rate: royalty-rate
        })
        true
      )
      false
    )
  )
)

(define-public (update-max-royalty-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-rate u2000) err-invalid-royalty)
    (var-set max-royalty-rate new-rate)
    (ok true)
  )
)

(define-public (withdraw-creator-earnings)
  (let
    (
      (earnings (get-creator-earnings tx-sender))
    )
    (asserts! (> earnings u0) err-insufficient-payment)
    (map-delete creator-earnings tx-sender)
    (try! (as-contract (stx-transfer? earnings tx-sender tx-sender)))
    (ok earnings)
  )
)

(define-read-only (get-sale-breakdown (token-id uint) (sale-price uint))
  (match (map-get? token-royalties token-id)
    royalty-info
    (let
      (
        (royalty-amount (calculate-royalty sale-price (get royalty-rate royalty-info)))
        (seller-amount (- sale-price royalty-amount))
      )
      (ok {
        total-price: sale-price,
        royalty-amount: royalty-amount,
        seller-amount: seller-amount,
        creator: (get creator royalty-info)
      })
    )
    (ok {
      total-price: sale-price,
      royalty-amount: u0,
      seller-amount: sale-price,
      creator: tx-sender
    })
  )
)

(define-public (emergency-clear-royalty (token-id uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-delete token-royalties token-id)
    (ok true)
  )
)

(define-read-only (is-royalty-enabled (token-id uint))
  (is-some (map-get? token-royalties token-id))
)

(define-read-only (get-offer (token-id uint) (offerer principal))
  (map-get? token-offers {token-id: token-id, offerer: offerer})
)

(define-read-only (is-offer-expired (token-id uint) (offerer principal))
  (match (get-offer token-id offerer)
    offer-data (> stacks-block-height (get expiry offer-data))
    true
  )
)

(define-public (make-offer (token-id uint) (amount uint) (expiry-blocks uint))
  (let
    (
      (token-owner (unwrap! (nft-get-owner? simple-nft token-id) err-token-not-found))
      (offer-key {token-id: token-id, offerer: tx-sender})
      (expiry-height (+ stacks-block-height expiry-blocks))
    )
    (asserts! (not (is-eq tx-sender token-owner)) err-cannot-offer-on-own-token)
    (asserts! (> amount u0) err-invalid-offer-amount)
    (asserts! (> expiry-blocks u0) err-invalid-offer-amount)
    (asserts! (is-none (get-offer token-id tx-sender)) err-offer-already-exists)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set token-offers offer-key {
      amount: amount,
      expiry: expiry-height
    })
    (ok true)
  )
)

(define-public (cancel-offer (token-id uint))
  (let
    (
      (offer-key {token-id: token-id, offerer: tx-sender})
      (offer-data (unwrap! (get-offer token-id tx-sender) err-offer-not-found))
      (offer-amount (get amount offer-data))
    )
    (map-delete token-offers offer-key)
    (try! (as-contract (stx-transfer? offer-amount tx-sender tx-sender)))
    (ok true)
  )
)

(define-public (accept-offer (token-id uint) (offerer principal))
  (let
    (
      (token-owner (unwrap! (nft-get-owner? simple-nft token-id) err-token-not-found))
      (offer-key {token-id: token-id, offerer: offerer})
      (offer-data (unwrap! (get-offer token-id offerer) err-offer-not-found))
      (offer-amount (get amount offer-data))
      (expiry (get expiry offer-data))
      (fee (/ (* offer-amount (var-get marketplace-fee)) u10000))
      (seller-amount (- offer-amount fee))
    )
    (asserts! (is-eq tx-sender token-owner) err-not-token-owner)
    (asserts! (<= stacks-block-height expiry) err-offer-expired)
    (map-delete token-offers offer-key)
    (map-delete token-listings token-id)
    (try! (as-contract (stx-transfer? seller-amount tx-sender tx-sender)))
    (try! (nft-transfer? simple-nft token-id tx-sender offerer))
    (map-set token-owners token-id offerer)
    (ok true)
  )
)

(define-public (cleanup-expired-offer (token-id uint) (offerer principal))
  (let
    (
      (offer-key {token-id: token-id, offerer: offerer})
      (offer-data (unwrap! (get-offer token-id offerer) err-offer-not-found))
      (offer-amount (get amount offer-data))
      (expiry (get expiry offer-data))
    )
    (asserts! (> stacks-block-height expiry) err-offer-not-found)
    (map-delete token-offers offer-key)
    (try! (as-contract (stx-transfer? offer-amount tx-sender offerer)))
    (ok true)
  )
)

(define-read-only (get-auction (token-id uint))
  (map-get? token-auctions token-id)
)

(define-read-only (get-bid (token-id uint) (bidder principal))
  (map-get? auction-bids {token-id: token-id, bidder: bidder})
)

(define-read-only (is-auction-ended (token-id uint))
  (match (get-auction token-id)
    auction-data (> stacks-block-height (get end-height auction-data))
    true
  )
)

(define-public (create-auction (token-id uint) (reserve-price uint) (duration-blocks uint))
  (let
    (
      (token-owner (unwrap! (nft-get-owner? simple-nft token-id) err-token-not-found))
      (end-height (+ stacks-block-height duration-blocks))
    )
    (asserts! (is-eq tx-sender token-owner) err-not-token-owner)
    (asserts! (> reserve-price u0) err-invalid-price)
    (asserts! (> duration-blocks u0) err-invalid-duration)
    (asserts! (is-none (get-auction token-id)) err-auction-already-exists)
    (map-delete token-listings token-id)
    (map-set token-auctions token-id {
      seller: tx-sender,
      reserve-price: reserve-price,
      end-height: end-height,
      highest-bid: u0,
      highest-bidder: none
    })
    (ok true)
  )
)

(define-public (place-bid (token-id uint) (bid-amount uint))
  (let
    (
      (auction-data (unwrap! (get-auction token-id) err-auction-not-found))
      (current-highest-bid (get highest-bid auction-data))
      (current-highest-bidder (get highest-bidder auction-data))
      (auction-seller (get seller auction-data))
      (end-height (get end-height auction-data))
      (existing-bid (default-to u0 (get-bid token-id tx-sender)))
      (total-bid (+ existing-bid bid-amount))
    )
    (asserts! (not (is-eq tx-sender auction-seller)) err-cannot-bid-on-own-auction)
    (asserts! (<= stacks-block-height end-height) err-auction-ended)
    (asserts! (> total-bid current-highest-bid) err-bid-too-low)
    (asserts! (>= total-bid (get reserve-price auction-data)) err-bid-too-low)
    (try! (stx-transfer? bid-amount tx-sender (as-contract tx-sender)))
    (map-set auction-bids {token-id: token-id, bidder: tx-sender} total-bid)
    (map-set token-auctions token-id {
      seller: auction-seller,
      reserve-price: (get reserve-price auction-data),
      end-height: end-height,
      highest-bid: total-bid,
      highest-bidder: (some tx-sender)
    })
    (ok true)
  )
)

(define-public (finalize-auction (token-id uint))
  (let
    (
      (auction-data (unwrap! (get-auction token-id) err-auction-not-found))
      (auction-seller (get seller auction-data))
      (highest-bid (get highest-bid auction-data))
      (highest-bidder (get highest-bidder auction-data))
      (end-height (get end-height auction-data))
      (fee (/ (* highest-bid (var-get marketplace-fee)) u10000))
      (seller-amount (- highest-bid fee))
    )
    (asserts! (> stacks-block-height end-height) err-auction-not-ended)
    (asserts! (> highest-bid u0) err-insufficient-payment)
    (match highest-bidder
      winner
      (begin
        (try! (as-contract (stx-transfer? seller-amount tx-sender auction-seller)))
        (try! (nft-transfer? simple-nft token-id auction-seller winner))
        (map-set token-owners token-id winner)
        (map-delete token-auctions token-id)
        (map-delete auction-bids {token-id: token-id, bidder: winner})
        (ok true)
      )
      err-auction-not-found
    )
  )
)

(define-public (cancel-auction (token-id uint))
  (let
    (
      (auction-data (unwrap! (get-auction token-id) err-auction-not-found))
      (auction-seller (get seller auction-data))
      (highest-bid (get highest-bid auction-data))
    )
    (asserts! (is-eq tx-sender auction-seller) err-not-token-owner)
    (asserts! (is-eq highest-bid u0) err-bid-too-low)
    (map-delete token-auctions token-id)
    (ok true)
  )
)

(define-public (withdraw-bid (token-id uint))
  (let
    (
      (auction-data (unwrap! (get-auction token-id) err-auction-not-found))
      (bid-amount (unwrap! (get-bid token-id tx-sender) err-offer-not-found))
      (highest-bidder (get highest-bidder auction-data))
      (end-height (get end-height auction-data))
    )
    (asserts! (> stacks-block-height end-height) err-auction-not-ended)
    (match highest-bidder
      winner
      (asserts! (not (is-eq tx-sender winner)) err-bid-too-low)
      true
    )
    (map-delete auction-bids {token-id: token-id, bidder: tx-sender})
    (try! (as-contract (stx-transfer? bid-amount tx-sender tx-sender)))
    (ok true)
  )
)

(define-public (emergency-cancel-auction (token-id uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-delete token-auctions token-id)
    (ok true)
  )
)

(define-read-only (get-bundle (bundle-id uint))
  (map-get? token-bundles bundle-id)
)

(define-read-only (get-last-bundle-id)
  (ok (- (var-get bundle-id-nonce) u1))
)

(define-private (verify-token-ownership (token-id uint) (owner principal))
  (is-eq (some owner) (nft-get-owner? simple-nft token-id))
)

(define-private (transfer-nft-to-buyer (token-id uint) (seller principal) (buyer principal))
  (begin
    (unwrap-panic (nft-transfer? simple-nft token-id seller buyer))
    (map-set token-owners token-id buyer)
    (map-delete token-listings token-id)
    true
  )
)

(define-public (create-bundle (token-ids (list 10 uint)) (bundle-price uint))
  (let
    (
      (bundle-id (var-get bundle-id-nonce))
      (tokens-count (len token-ids))
    )
    (asserts! (> tokens-count u1) err-invalid-bundle)
    (asserts! (> bundle-price u0) err-invalid-price)
    (asserts! (<= tokens-count u10) err-bundle-limit-exceeded)
    (asserts! (is-eq (len (filter check-ownership-wrapper token-ids)) tokens-count) err-not-token-owner)
    (map-set token-bundles bundle-id {
      seller: tx-sender,
      price: bundle-price,
      token-ids: token-ids,
      active: true
    })
    (var-set bundle-id-nonce (+ bundle-id u1))
    (ok bundle-id)
  )
)

(define-private (check-ownership-wrapper (token-id uint))
  (verify-token-ownership token-id tx-sender)
)

(define-public (buy-bundle (bundle-id uint))
  (let
    (
      (bundle-data (unwrap! (get-bundle bundle-id) err-bundle-not-found))
      (seller (get seller bundle-data))
      (price (get price bundle-data))
      (token-ids (get token-ids bundle-data))
      (is-active (get active bundle-data))
      (fee (/ (* price (var-get marketplace-fee)) u10000))
      (seller-amount (- price fee))
    )
    (asserts! is-active err-bundle-not-found)
    (asserts! (not (is-eq tx-sender seller)) err-cannot-buy-own-token)
    (var-set temp-seller seller)
    (var-set temp-buyer tx-sender)
    (try! (stx-transfer? price tx-sender (as-contract tx-sender)))
    (try! (as-contract (stx-transfer? seller-amount tx-sender seller)))
    (ok (map transfer-bundle-nft-wrapper token-ids))
  )
)

(define-data-var temp-seller principal tx-sender)
(define-data-var temp-buyer principal tx-sender)

(define-private (transfer-bundle-nft-wrapper (token-id uint))
  (transfer-nft-to-buyer token-id (var-get temp-seller) (var-get temp-buyer))
)

(define-public (cancel-bundle (bundle-id uint))
  (let
    (
      (bundle-data (unwrap! (get-bundle bundle-id) err-bundle-not-found))
      (seller (get seller bundle-data))
      (is-active (get active bundle-data))
    )
    (asserts! is-active err-bundle-not-found)
    (asserts! (is-eq tx-sender seller) err-not-token-owner)
    (map-set token-bundles bundle-id {
      seller: seller,
      price: (get price bundle-data),
      token-ids: (get token-ids bundle-data),
      active: false
    })
    (ok true)
  )
)

(define-public (update-bundle-price (bundle-id uint) (new-price uint))
  (let
    (
      (bundle-data (unwrap! (get-bundle bundle-id) err-bundle-not-found))
      (seller (get seller bundle-data))
      (is-active (get active bundle-data))
    )
    (asserts! is-active err-bundle-not-found)
    (asserts! (is-eq tx-sender seller) err-not-token-owner)
    (asserts! (> new-price u0) err-invalid-price)
    (map-set token-bundles bundle-id {
      seller: seller,
      price: new-price,
      token-ids: (get token-ids bundle-data),
      active: true
    })
    (ok true)
  )
)
