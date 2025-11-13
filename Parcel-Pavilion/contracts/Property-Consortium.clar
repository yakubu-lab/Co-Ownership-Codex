;; Real Estate Fractional Ownership Contract
;; Represents property shares backed by real estate assets

;; Constants
(define-constant platform-controller tx-sender)
(define-constant err-controller-only (err u300))
(define-constant err-not-shareholder (err u301))
(define-constant err-insufficient-shares (err u302))
(define-constant err-property-not-found (err u303))
(define-constant err-invalid-share-count (err u304))
(define-constant err-platform-suspended (err u305))
(define-constant err-unauthorized-action (err u306))
(define-constant err-invalid-address (err u307))
(define-constant err-invalid-data (err u308))
(define-constant max-shares u340282366920938463463374607431768211455)

;; Data Variables
(define-data-var share-title (string-ascii 32) "Property Shares")
(define-data-var share-ticker (string-ascii 10) "PSHARE")
(define-data-var share-division uint u8)
(define-data-var total-shares uint u0)
(define-data-var platform-suspended bool false)
(define-data-var share-creation-enabled bool true)
(define-data-var share-destruction-enabled bool true)

;; Data Maps
(define-map shareholder-registry principal uint)
(define-map delegation-rights {shareholder: principal, trustee: principal} uint)
(define-map certified-brokers principal bool)
(define-map property-ledger 
  uint 
  {
    square-footage: uint,
    valuation: uint,
    address: (string-ascii 100),
    broker: principal,
    deed-hash: (buff 32)
  }
)
(define-map property-sequence uint uint)

;; Private Functions
(define-private (is-platform-controller)
  (is-eq tx-sender platform-controller)
)

(define-private (is-certified-broker)
  (or (is-platform-controller)
      (default-to false (map-get? certified-brokers tx-sender))
  )
)

(define-private (check-platform-status)
  (if (var-get platform-suspended)
    err-platform-suspended
    (ok true)
  )
)

;; Read-only Functions
(define-read-only (get-share-title)
  (ok (var-get share-title))
)

(define-read-only (get-share-ticker) 
  (ok (var-get share-ticker))
)

(define-read-only (get-share-division)
  (ok (var-get share-division))
)

(define-read-only (get-total-shares)
  (ok (var-get total-shares))
)

(define-read-only (get-shareholder-balance (shareholder principal))
  (ok (default-to u0 (map-get? shareholder-registry shareholder)))
)

(define-read-only (get-delegation-rights (shareholder principal) (trustee principal))
  (ok (default-to u0 (map-get? delegation-rights {shareholder: shareholder, trustee: trustee})))
)

(define-read-only (is-platform-suspended)
  (ok (var-get platform-suspended))
)

(define-read-only (get-property-info (property-id uint))
  (ok (map-get? property-ledger property-id))
)

(define-read-only (get-property-sequence)
  (ok (default-to u0 (map-get? property-sequence u0)))
)

;; Internal Transfer Function
(define-private (process-share-transfer (sender principal) (recipient principal) (share-count uint))
  (let (
    (sender-shares (default-to u0 (map-get? shareholder-registry sender)))
  )
    (if (>= sender-shares share-count)
      (begin
        (map-set shareholder-registry sender (- sender-shares share-count))
        (map-set shareholder-registry recipient 
          (+ (default-to u0 (map-get? shareholder-registry recipient)) share-count))
        (ok true)
      )
      err-insufficient-shares
    )
  )
)

;; Public Functions
(define-public (move-shares (share-count uint) (recipient principal) (memo (optional (buff 34))))
  (begin
    (try! (check-platform-status))
    (asserts! (and (> share-count u0) (<= share-count max-shares)) err-invalid-share-count)
    (asserts! (and (not (is-eq recipient (as-contract tx-sender))) 
                   (not (is-eq recipient 'SP000000000000000000002Q6VF78))) err-invalid-address)
    (try! (process-share-transfer tx-sender recipient share-count))
    (print {action: "move-shares", sender: tx-sender, recipient: recipient, share-count: share-count, memo: memo})
    (ok true)
  )
)

(define-public (trustee-move (shareholder principal) (recipient principal) (share-count uint))
  (let (
    (delegation (default-to u0 (map-get? delegation-rights {shareholder: shareholder, trustee: tx-sender})))
  )
    (try! (check-platform-status))
    (asserts! (and (> share-count u0) (<= share-count max-shares)) err-invalid-share-count)
    (asserts! (and (not (is-eq shareholder (as-contract tx-sender))) 
                   (not (is-eq shareholder 'SP000000000000000000002Q6VF78))) err-invalid-address)
    (asserts! (and (not (is-eq recipient (as-contract tx-sender))) 
                   (not (is-eq recipient 'SP000000000000000000002Q6VF78))) err-invalid-address)
    (asserts! (>= delegation share-count) err-insufficient-shares)
    (try! (process-share-transfer shareholder recipient share-count))
    (map-set delegation-rights {shareholder: shareholder, trustee: tx-sender} (- delegation share-count))
    (print {action: "trustee-move", shareholder: shareholder, recipient: recipient, share-count: share-count, trustee: tx-sender})
    (ok true)
  )
)

(define-public (authorize-trustee (trustee principal) (share-count uint))
  (begin
    (try! (check-platform-status))
    (asserts! (and (> share-count u0) (<= share-count max-shares)) err-invalid-share-count)
    (asserts! (and (not (is-eq trustee (as-contract tx-sender))) 
                   (not (is-eq trustee 'SP000000000000000000002Q6VF78))) err-invalid-address)
    (map-set delegation-rights {shareholder: tx-sender, trustee: trustee} share-count)
    (print {action: "authorize-trustee", shareholder: tx-sender, trustee: trustee, share-count: share-count})
    (ok true)
  )
)

(define-public (create-shares (recipient principal) (share-count uint) (property-id uint))
  (begin
    (asserts! (is-certified-broker) err-unauthorized-action)
    (asserts! (var-get share-creation-enabled) err-platform-suspended)
    (asserts! (and (> share-count u0) (<= share-count max-shares)) err-invalid-share-count)
    (asserts! (and (not (is-eq recipient (as-contract tx-sender))) 
                   (not (is-eq recipient 'SP000000000000000000002Q6VF78))) err-invalid-address)
    (asserts! (is-some (map-get? property-ledger property-id)) err-property-not-found)
    
    (var-set total-shares (+ (var-get total-shares) share-count))
    (map-set shareholder-registry recipient 
      (+ (default-to u0 (map-get? shareholder-registry recipient)) share-count))
    (print {action: "create-shares", recipient: recipient, share-count: share-count, property-id: property-id})
    (ok true)
  )
)

(define-public (destroy-shares (share-count uint))
  (let (
    (current-shares (default-to u0 (map-get? shareholder-registry tx-sender)))
  )
    (asserts! (var-get share-destruction-enabled) err-platform-suspended)
    (asserts! (and (> share-count u0) (<= share-count max-shares)) err-invalid-share-count)
    (asserts! (>= current-shares share-count) err-insufficient-shares)
    
    (var-set total-shares (- (var-get total-shares) share-count))
    (map-set shareholder-registry tx-sender (- current-shares share-count))
    (print {action: "destroy-shares", shareholder: tx-sender, share-count: share-count})
    (ok true)
  )
)

(define-public (register-property 
  (square-footage uint) 
  (valuation uint) 
  (address (string-ascii 100))
  (broker principal)
  (deed-hash (buff 32))
)
  (let (
    (property-id (+ (default-to u0 (map-get? property-sequence u0)) u1))
  )
    (asserts! (is-certified-broker) err-unauthorized-action)
    (asserts! (and (> square-footage u0) (<= square-footage max-shares)) err-invalid-share-count)
    (asserts! (<= valuation u1000) err-invalid-share-count)
    (asserts! (> (len address) u0) err-invalid-data)
    (asserts! (and (not (is-eq broker (as-contract tx-sender))) 
                   (not (is-eq broker 'SP000000000000000000002Q6VF78))) err-invalid-address)
    (asserts! (is-eq (len deed-hash) u32) err-invalid-data)
    
    (map-set property-ledger property-id {
      square-footage: square-footage,
      valuation: valuation,
      address: address,
      broker: broker,
      deed-hash: deed-hash
    })
    (map-set property-sequence u0 property-id)
    (print {action: "register-property", property-id: property-id, square-footage: square-footage, valuation: valuation})
    (ok property-id)
  )
)

;; Administrative Functions
(define-public (set-platform-suspension (suspended bool))
  (begin
    (asserts! (is-platform-controller) err-controller-only)
    (var-set platform-suspended suspended)
    (print {action: "suspension-change", suspended: suspended})
    (ok true)
  )
)

(define-public (toggle-share-creation (enabled bool))
  (begin
    (asserts! (is-platform-controller) err-controller-only)
    (var-set share-creation-enabled enabled)
    (ok true)
  )
)

(define-public (toggle-share-destruction (enabled bool))
  (begin
    (asserts! (is-platform-controller) err-controller-only)
    (var-set share-destruction-enabled enabled)
    (ok true)
  )
)

(define-public (certify-broker (broker principal))
  (begin
    (asserts! (is-platform-controller) err-controller-only)
    (asserts! (and (not (is-eq broker (as-contract tx-sender))) 
                   (not (is-eq broker 'SP000000000000000000002Q6VF78))) err-invalid-address)
    (map-set certified-brokers broker true)
    (print {action: "broker-certified", broker: broker})
    (ok true)
  )
)

(define-public (revoke-broker (broker principal))
  (begin
    (asserts! (is-platform-controller) err-controller-only)
    (asserts! (and (not (is-eq broker (as-contract tx-sender))) 
                   (not (is-eq broker 'SP000000000000000000002Q6VF78))) err-invalid-address)
    (map-delete certified-brokers broker)
    (print {action: "broker-revoked", broker: broker})
    (ok true)
  )
)

;; Emergency Functions
(define-public (emergency-share-recovery (source principal) (destination principal) (share-count uint))
  (begin
    (asserts! (is-platform-controller) err-controller-only)
    (asserts! (var-get platform-suspended) err-platform-suspended)
    (asserts! (and (> share-count u0) (<= share-count max-shares)) err-invalid-share-count)
    (asserts! (and (not (is-eq source (as-contract tx-sender))) 
                   (not (is-eq source 'SP000000000000000000002Q6VF78))) err-invalid-address)
    (asserts! (and (not (is-eq destination (as-contract tx-sender))) 
                   (not (is-eq destination 'SP000000000000000000002Q6VF78))) err-invalid-address)
    (try! (process-share-transfer source destination share-count))
    (print {action: "emergency-share-recovery", source: source, destination: destination, share-count: share-count})
    (ok true)
  )
)