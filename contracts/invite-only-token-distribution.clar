(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-invited (err u101))
(define-constant err-already-claimed (err u102))
(define-constant err-no-tokens-left (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-transfer-failed (err u105))
(define-constant err-invite-not-found (err u106))
(define-constant err-insufficient-balance (err u107))

(define-fungible-token invite-token)

(define-data-var token-name (string-ascii 32) "InviteToken")
(define-data-var token-symbol (string-ascii 10) "INVITE")
(define-data-var token-decimals uint u6)
(define-data-var total-supply uint u0)
(define-data-var max-supply uint u1000000)
(define-data-var tokens-per-invite uint u100)
(define-data-var contract-admin principal contract-owner)

(define-map invites principal bool)
(define-map claimed-invites principal bool)
(define-map invite-amounts principal uint)
(define-map user-balances principal uint)

(define-read-only (get-name)
    (ok (var-get token-name)))

(define-read-only (get-symbol)
    (ok (var-get token-symbol)))

(define-read-only (get-decimals)
    (ok (var-get token-decimals)))

(define-read-only (get-balance (user principal))
    (ok (ft-get-balance invite-token user)))

(define-read-only (get-total-supply)
    (ok (ft-get-supply invite-token)))

(define-read-only (get-max-supply)
    (ok (var-get max-supply)))

(define-read-only (get-tokens-per-invite)
    (ok (var-get tokens-per-invite)))

(define-read-only (is-invited (user principal))
    (default-to false (map-get? invites user)))

(define-read-only (has-claimed (user principal))
    (default-to false (map-get? claimed-invites user)))

(define-read-only (get-invite-amount (user principal))
    (default-to (var-get tokens-per-invite) (map-get? invite-amounts user)))

(define-read-only (get-contract-admin)
    (ok (var-get contract-admin)))

(define-read-only (get-remaining-supply)
    (let ((current-supply (ft-get-supply invite-token))
          (max-supply-val (var-get max-supply)))
        (ok (- max-supply-val current-supply))))

(define-private (is-contract-admin)
    (is-eq tx-sender (var-get contract-admin)))

(define-public (set-contract-admin (new-admin principal))
    (begin
        (asserts! (is-contract-admin) err-owner-only)
        (ok (var-set contract-admin new-admin))))

(define-public (set-token-info (name (string-ascii 32)) (symbol (string-ascii 10)) (decimals uint))
    (begin
        (asserts! (is-contract-admin) err-owner-only)
        (var-set token-name name)
        (var-set token-symbol symbol)
        (var-set token-decimals decimals)
        (ok true)))

(define-public (set-max-supply (new-max-supply uint))
    (begin
        (asserts! (is-contract-admin) err-owner-only)
        (asserts! (> new-max-supply (ft-get-supply invite-token)) err-invalid-amount)
        (ok (var-set max-supply new-max-supply))))

(define-public (set-tokens-per-invite (amount uint))
    (begin
        (asserts! (is-contract-admin) err-owner-only)
        (asserts! (> amount u0) err-invalid-amount)
        (ok (var-set tokens-per-invite amount))))

(define-public (add-invite (user principal))
    (begin
        (asserts! (is-contract-admin) err-owner-only)
        (map-set invites user true)
        (ok true)))

(define-public (add-invite-with-amount (user principal) (amount uint))
    (begin
        (asserts! (is-contract-admin) err-owner-only)
        (asserts! (> amount u0) err-invalid-amount)
        (map-set invites user true)
        (map-set invite-amounts user amount)
        (ok true)))

(define-public (remove-invite (user principal))
    (begin
        (asserts! (is-contract-admin) err-owner-only)
        (map-delete invites user)
        (map-delete invite-amounts user)
        (ok true)))

(define-public (add-multiple-invites (users (list 50 principal)))
    (begin
        (asserts! (is-contract-admin) err-owner-only)
        (ok (map add-single-invite users))))

(define-private (add-single-invite (user principal))
    (map-set invites user true))

(define-public (claim-tokens)
    (let ((user tx-sender)
          (invite-amount (get-invite-amount tx-sender))
          (current-supply (ft-get-supply invite-token))
          (max-supply-val (var-get max-supply)))
        (asserts! (is-invited user) err-not-invited)
        (asserts! (not (has-claimed user)) err-already-claimed)
        (asserts! (<= (+ current-supply invite-amount) max-supply-val) err-no-tokens-left)
        (try! (ft-mint? invite-token invite-amount user))
        (map-set claimed-invites user true)
        (ok invite-amount)))

(define-public (transfer (amount uint) (from principal) (to principal) (memo (optional (buff 34))))
    (begin
        (asserts! (is-eq from tx-sender) err-owner-only)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (<= amount (ft-get-balance invite-token from)) err-insufficient-balance)
        (try! (ft-transfer? invite-token amount from to))
        (match memo to-print (print to-print) 0x)
        (ok true)))

(define-public (mint-to-user (user principal) (amount uint))
    (let ((current-supply (ft-get-supply invite-token))
          (max-supply-val (var-get max-supply)))
        (asserts! (is-contract-admin) err-owner-only)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (<= (+ current-supply amount) max-supply-val) err-no-tokens-left)
        (try! (ft-mint? invite-token amount user))
        (ok amount)))

(define-public (burn-tokens (amount uint))
    (begin
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (<= amount (ft-get-balance invite-token tx-sender)) err-insufficient-balance)
        (try! (ft-burn? invite-token amount tx-sender))
        (ok amount)))

(define-public (admin-burn (user principal) (amount uint))
    (begin
        (asserts! (is-contract-admin) err-owner-only)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (<= amount (ft-get-balance invite-token user)) err-insufficient-balance)
        (try! (ft-burn? invite-token amount user))
        (ok amount)))

(define-read-only (get-invite-status (user principal))
    (ok {
        invited: (is-invited user),
        claimed: (has-claimed user),
        amount: (get-invite-amount user)
    }))

(define-read-only (get-contract-info)
    (ok {
        name: (var-get token-name),
        symbol: (var-get token-symbol),
        decimals: (var-get token-decimals),
        total-supply: (ft-get-supply invite-token),
        max-supply: (var-get max-supply),
        tokens-per-invite: (var-get tokens-per-invite),
        admin: (var-get contract-admin)
    }))

(define-public (emergency-pause)
    (begin
        (asserts! (is-contract-admin) err-owner-only)
        (ok "Contract paused - implement pause logic as needed")))

(define-read-only (can-claim (user principal))
    (ok (and (is-invited user) (not (has-claimed user)))))
