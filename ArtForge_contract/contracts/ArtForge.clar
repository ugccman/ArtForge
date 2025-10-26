;; title: ArtForge
;; version: 1.0.0
;; summary: An NFT generator where artists can lock base layers and allow collectors to forge collaborative art NFTs
;; description: Artists create base layers that can be combined with traits to forge unique collaborative NFTs

;; traits
;; Define SIP-009 NFT trait locally
(define-trait sip009-nft-trait
    (
        (get-last-token-id () (response uint uint))
        (get-token-uri (uint) (response (optional (string-ascii 256)) uint))
        (get-owner (uint) (response (optional principal) uint))
        (transfer (uint principal principal) (response bool uint))
    )
)

;; token definitions
(define-non-fungible-token artforge-nft uint)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-params (err u104))
(define-constant err-base-layer-locked (err u105))
(define-constant err-nft-exists (err u106))

;; data vars
(define-data-var last-token-id uint u0)
(define-data-var last-base-layer-id uint u0)
(define-data-var platform-fee-percentage uint u250) ;; 2.5% in basis points (250/10000)

;; data maps

;; Base layer structure - created by artists
(define-map base-layers
    uint
    {
        artist: principal,
        name: (string-ascii 50),
        ipfs-hash: (string-ascii 100),
        is-locked: bool,
        forge-price: uint,
        created-at: uint
    }
)

;; Traits that can be added to base layers
(define-map traits
    uint
    {
        creator: principal,
        name: (string-ascii 50),
        ipfs-hash: (string-ascii 100),
        trait-type: (string-ascii 20),
        created-at: uint
    }
)

;; Forged NFTs - combination of base layer and traits
(define-map forged-nfts
    uint
    {
        owner: principal,
        base-layer-id: uint,
        trait-ids: (list 10 uint),
        metadata-uri: (string-ascii 256),
        forged-at: uint
    }
)

;; Track trait count
(define-data-var last-trait-id uint u0)

;; Track earnings for artists
(define-map artist-earnings principal uint)

;; SIP-009 NFT trait implementation

(define-read-only (get-last-token-id)
    (ok (var-get last-token-id))
)

(define-read-only (get-token-uri (token-id uint))
    (ok (some (get metadata-uri (unwrap! (map-get? forged-nfts token-id) (err err-not-found)))))
)

(define-read-only (get-owner (token-id uint))
    (ok (nft-get-owner? artforge-nft token-id))
)

(define-public (transfer (token-id uint) (sender principal) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender sender) err-unauthorized)
        (nft-transfer? artforge-nft token-id sender recipient)
    )
)

;; Public functions

;; Create a new base layer
(define-public (create-base-layer (name (string-ascii 50)) (ipfs-hash (string-ascii 100)) (forge-price uint))
    (let
        (
            (new-id (+ (var-get last-base-layer-id) u1))
        )
        (asserts! (> (len name) u0) err-invalid-params)
        (asserts! (> (len ipfs-hash) u0) err-invalid-params)

        (map-set base-layers new-id
            {
                artist: tx-sender,
                name: name,
                ipfs-hash: ipfs-hash,
                is-locked: false,
                forge-price: forge-price,
                created-at: stacks-block-height
            }
        )
        (var-set last-base-layer-id new-id)
        (ok new-id)
    )
)

;; Lock a base layer (artist can no longer modify)
(define-public (lock-base-layer (layer-id uint))
    (let
        (
            (layer (unwrap! (map-get? base-layers layer-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get artist layer)) err-unauthorized)
        (asserts! (is-eq (get is-locked layer) false) err-base-layer-locked)

        (map-set base-layers layer-id
            (merge layer { is-locked: true })
        )
        (ok true)
    )
)

;; Create a trait
(define-public (create-trait (name (string-ascii 50)) (ipfs-hash (string-ascii 100)) (trait-type (string-ascii 20)))
    (let
        (
            (new-id (+ (var-get last-trait-id) u1))
        )
        (asserts! (> (len name) u0) err-invalid-params)
        (asserts! (> (len ipfs-hash) u0) err-invalid-params)
        (asserts! (> (len trait-type) u0) err-invalid-params)

        (map-set traits new-id
            {
                creator: tx-sender,
                name: name,
                ipfs-hash: ipfs-hash,
                trait-type: trait-type,
                created-at: stacks-block-height
            }
        )
        (var-set last-trait-id new-id)
        (ok new-id)
    )
)

;; Forge a new NFT by combining base layer and traits
(define-public (forge-nft (base-layer-id uint) (trait-ids (list 10 uint)) (metadata-uri (string-ascii 256)))
    (let
        (
            (base-layer (unwrap! (map-get? base-layers base-layer-id) err-not-found))
            (new-token-id (+ (var-get last-token-id) u1))
            (forge-price (get forge-price base-layer))
            (platform-fee (/ (* forge-price (var-get platform-fee-percentage)) u10000))
            (artist-payment (- forge-price platform-fee))
        )
        ;; Verify base layer is locked
        (asserts! (get is-locked base-layer) err-base-layer-locked)

        ;; Verify NFT doesn't already exist
        (asserts! (is-none (map-get? forged-nfts new-token-id)) err-nft-exists)

        ;; Process payment if forge price > 0
        (if (> forge-price u0)
            (begin
                ;; Transfer payment to artist
                (try! (stx-transfer? artist-payment tx-sender (get artist base-layer)))
                ;; Transfer platform fee to contract owner
                (try! (stx-transfer? platform-fee tx-sender contract-owner))
            )
            true
        )

        ;; Mint NFT
        (try! (nft-mint? artforge-nft new-token-id tx-sender))

        ;; Store forged NFT data
        (map-set forged-nfts new-token-id
            {
                owner: tx-sender,
                base-layer-id: base-layer-id,
                trait-ids: trait-ids,
                metadata-uri: metadata-uri,
                forged-at: stacks-block-height
            }
        )

        ;; Update artist earnings
        (map-set artist-earnings
            (get artist base-layer)
            (+ (default-to u0 (map-get? artist-earnings (get artist base-layer))) artist-payment)
        )

        (var-set last-token-id new-token-id)
        (ok new-token-id)
    )
)

;; Update base layer forge price (only before locking)
(define-public (update-forge-price (layer-id uint) (new-price uint))
    (let
        (
            (layer (unwrap! (map-get? base-layers layer-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get artist layer)) err-unauthorized)
        (asserts! (is-eq (get is-locked layer) false) err-base-layer-locked)

        (map-set base-layers layer-id
            (merge layer { forge-price: new-price })
        )
        (ok true)
    )
)

;; Update platform fee (contract owner only)
(define-public (update-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee u1000) err-invalid-params) ;; Max 10%
        (var-set platform-fee-percentage new-fee)
        (ok true)
    )
)

;; Read-only functions

(define-read-only (get-base-layer (layer-id uint))
    (ok (map-get? base-layers layer-id))
)

(define-read-only (get-trait (trait-id uint))
    (ok (map-get? traits trait-id))
)

(define-read-only (get-forged-nft (token-id uint))
    (ok (map-get? forged-nfts token-id))
)

(define-read-only (get-artist-earnings (artist principal))
    (ok (default-to u0 (map-get? artist-earnings artist)))
)

(define-read-only (get-platform-fee)
    (ok (var-get platform-fee-percentage))
)

(define-read-only (get-last-base-layer-id)
    (ok (var-get last-base-layer-id))
)

(define-read-only (get-last-trait-id)
    (ok (var-get last-trait-id))
)

;; Check if base layer is locked
(define-read-only (is-base-layer-locked (layer-id uint))
    (match (map-get? base-layers layer-id)
        layer (ok (get is-locked layer))
        err-not-found
    )
)
