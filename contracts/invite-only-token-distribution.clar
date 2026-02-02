(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-invited (err u101))
(define-constant err-already-claimed (err u102))
(define-constant err-no-tokens-left (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-transfer-failed (err u105))
(define-constant err-invite-not-found (err u106))
(define-constant err-insufficient-balance (err u107))
(define-constant err-no-vesting-schedule (err u108))
(define-constant err-tokens-not-vested (err u109))
(define-constant err-vesting-already-exists (err u110))
(define-constant err-insufficient-allowance (err u111))
(define-constant err-cannot-approve-self (err u112))
(define-constant err-claim-window-closed (err u113))

(define-fungible-token invite-token)

(define-data-var token-name (string-ascii 32) "InviteToken")
(define-data-var token-symbol (string-ascii 10) "INVITE")
(define-data-var token-decimals uint u6)
(define-data-var total-supply uint u0)
(define-data-var max-supply uint u1000000)
(define-data-var tokens-per-invite uint u100)
(define-data-var contract-admin principal contract-owner)
(define-data-var claim-start uint u0)
(define-data-var claim-end uint u0)

(define-constant err-schedule-not-found (err u114))
(define-constant err-execution-too-early (err u115))
(define-constant err-already-executed (err u116))
(define-constant err-unauthorized (err u117))
(define-constant err-list-length-mismatch (err u118))

(define-data-var next-schedule-id uint u1)

(define-map invites principal bool)
(define-map claimed-invites principal bool)
(define-map invite-amounts principal uint)
(define-map user-balances principal uint)
(define-map vesting-schedules principal {
    total-amount: uint,
    claimed-amount: uint,
    start-block: uint,
    cliff-blocks: uint,
    vesting-blocks: uint
})
(define-map vested-amounts principal uint)
(define-map allowances { owner: principal, spender: principal } uint)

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

(define-read-only (get-claim-window)
    (ok { start: (var-get claim-start), end: (var-get claim-end) }))

(define-private (is-window-open)
    (let ((start (var-get claim-start))
          (end (var-get claim-end))
          (height stacks-block-height))
        (if (and (is-eq start u0) (is-eq end u0))
            true
            (and (<= start height) (<= height end)))))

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

(define-public (set-claim-window (start uint) (end uint))
    (begin
        (asserts! (is-contract-admin) err-owner-only)
        (asserts! (> start u0) err-invalid-amount)
        (asserts! (> end start) err-invalid-amount)
        (var-set claim-start start)
        (var-set claim-end end)
        (ok true)))

(define-public (disable-claim-window)
    (begin
        (asserts! (is-contract-admin) err-owner-only)
        (var-set claim-start u0)
        (var-set claim-end u0)
        (ok true)))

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


(define-private (add-single-invite (user principal))
    (map-set invites user true))

(define-public (claim-tokens)
    (let ((user tx-sender)
          (invite-amount (get-invite-amount tx-sender))
          (current-supply (ft-get-supply invite-token))
          (max-supply-val (var-get max-supply)))
        (asserts! (is-window-open) err-claim-window-closed)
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

(define-read-only (can-claim-now (user principal))
    (ok (and (and (is-invited user) (not (has-claimed user))) (is-window-open))))

(define-private (calculate-vested-amount (user principal))
    (match (map-get? vesting-schedules user)
        schedule 
        (let ((current-block stacks-block-height)
              (start-block (get start-block schedule))
              (cliff-blocks (get cliff-blocks schedule))
              (vesting-blocks (get vesting-blocks schedule))
              (total-amount (get total-amount schedule)))
            (if (< current-block (+ start-block cliff-blocks))
                u0
                (if (>= current-block (+ start-block vesting-blocks))
                    total-amount
                    (let ((vesting-period (- current-block (+ start-block cliff-blocks)))
                          (total-vesting-period (- vesting-blocks cliff-blocks)))
                        (/ (* total-amount vesting-period) total-vesting-period)))))
        u0))

(define-read-only (get-vesting-schedule (user principal))
    (ok (map-get? vesting-schedules user)))

(define-read-only (get-vested-amount (user principal))
    (ok (calculate-vested-amount user)))

(define-read-only (get-claimable-vested-amount (user principal))
    (match (map-get? vesting-schedules user)
        schedule
        (let ((vested-amount (calculate-vested-amount user))
              (claimed-amount (get claimed-amount schedule)))
            (ok (- vested-amount claimed-amount)))
        (ok u0)))

(define-public (create-vesting-schedule (user principal) (total-amount uint) (cliff-blocks uint) (vesting-blocks uint))
    (let ((current-block stacks-block-height))
        (asserts! (is-contract-admin) err-owner-only)
        (asserts! (> total-amount u0) err-invalid-amount)
        (asserts! (> vesting-blocks cliff-blocks) err-invalid-amount)
        (asserts! (is-none (map-get? vesting-schedules user)) err-vesting-already-exists)
        (map-set vesting-schedules user {
            total-amount: total-amount,
            claimed-amount: u0,
            start-block: current-block,
            cliff-blocks: cliff-blocks,
            vesting-blocks: vesting-blocks
        })
        (ok true)))

(define-public (claim-vested-tokens)
    (let ((user tx-sender))
        (match (map-get? vesting-schedules user)
            schedule
            (let ((vested-amount (calculate-vested-amount user))
                  (claimed-amount (get claimed-amount schedule))
                  (claimable-amount (- vested-amount claimed-amount))
                  (current-supply (ft-get-supply invite-token))
                  (max-supply-val (var-get max-supply)))
                (asserts! (> claimable-amount u0) err-tokens-not-vested)
                (asserts! (<= (+ current-supply claimable-amount) max-supply-val) err-no-tokens-left)
                (try! (ft-mint? invite-token claimable-amount user))
                (map-set vesting-schedules user (merge schedule { claimed-amount: vested-amount }))
                (ok claimable-amount))
            err-no-vesting-schedule)))

(define-public (revoke-vesting-schedule (user principal))
    (begin
        (asserts! (is-contract-admin) err-owner-only)
        (match (map-get? vesting-schedules user)
            schedule
            (let ((claimed-amount (get claimed-amount schedule))
                  (unclaimed-balance (- (get total-amount schedule) claimed-amount)))
                (map-delete vesting-schedules user)
                (if (> unclaimed-balance u0)
                    (ok { revoked: true, unclaimed-tokens: unclaimed-balance })
                    (ok { revoked: true, unclaimed-tokens: u0 })))
            err-no-vesting-schedule)))

(define-read-only (get-allowance (owner principal) (spender principal))
    (ok (default-to u0 (map-get? allowances { owner: owner, spender: spender }))))

(define-public (approve (spender principal) (amount uint))
    (let ((owner tx-sender))
        (asserts! (not (is-eq owner spender)) err-cannot-approve-self)
        (map-set allowances { owner: owner, spender: spender } amount)
        (print { action: "approve", owner: owner, spender: spender, amount: amount })
        (ok true)))

(define-public (increase-allowance (spender principal) (increment uint))
    (let ((owner tx-sender)
          (current-allowance (default-to u0 (map-get? allowances { owner: owner, spender: spender }))))
        (asserts! (not (is-eq owner spender)) err-cannot-approve-self)
        (map-set allowances { owner: owner, spender: spender } (+ current-allowance increment))
        (ok (+ current-allowance increment))))

(define-public (decrease-allowance (spender principal) (decrement uint))
    (let ((owner tx-sender)
          (current-allowance (default-to u0 (map-get? allowances { owner: owner, spender: spender }))))
        (asserts! (not (is-eq owner spender)) err-cannot-approve-self)
        (asserts! (>= current-allowance decrement) err-insufficient-allowance)
        (map-set allowances { owner: owner, spender: spender } (- current-allowance decrement))
        (ok (- current-allowance decrement))))

(define-public (transfer-from (owner principal) (recipient principal) (amount uint))
    (let ((spender tx-sender)
          (current-allowance (default-to u0 (map-get? allowances { owner: owner, spender: spender }))))
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (>= current-allowance amount) err-insufficient-allowance)
        (asserts! (<= amount (ft-get-balance invite-token owner)) err-insufficient-balance)
        (try! (ft-transfer? invite-token amount owner recipient))
        (map-set allowances { owner: owner, spender: spender } (- current-allowance amount))
        (print { action: "transfer-from", owner: owner, spender: spender, recipient: recipient, amount: amount })
        (ok true)))

(define-public (revoke-allowance (spender principal))
    (let ((owner tx-sender))
        (map-delete allowances { owner: owner, spender: spender })
        (ok true)))


(define-map scheduled-transfers uint { from: principal, to: principal, amount: uint, execute-block: uint, executed: bool })

(define-read-only (get-next-schedule-id)
    (ok (var-get next-schedule-id)))

(define-read-only (get-scheduled-transfer (id uint))
    (ok (map-get? scheduled-transfers id)))

(define-public (schedule-transfer (to principal) (amount uint) (execute-block uint))
    (let ((from tx-sender)
          (current-height stacks-block-height)
          (id (var-get next-schedule-id)))
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (> execute-block current-height) err-invalid-amount)
        (asserts! (<= amount (ft-get-balance invite-token from)) err-insufficient-balance)
        (map-set scheduled-transfers id { from: from, to: to, amount: amount, execute-block: execute-block, executed: false })
        (var-set next-schedule-id (+ id u1))
        (ok id)))

(define-public (execute-scheduled-transfer (id uint))
    (match (map-get? scheduled-transfers id)
        schedule
        (let ((from (get from schedule))
              (to (get to schedule))
              (amount (get amount schedule))
              (execute-block (get execute-block schedule))
              (executed (get executed schedule))
              (height stacks-block-height))
            (asserts! (not executed) err-already-executed)
            (asserts! (>= height execute-block) err-execution-too-early)
            (asserts! (<= amount (ft-get-balance invite-token from)) err-insufficient-balance)
            (try! (ft-transfer? invite-token amount from to))
            (map-set scheduled-transfers id (merge schedule { executed: true }))
            (ok true))
        err-schedule-not-found))

(define-private (batch-transfer-step (recipient principal) (amount uint))
    (unwrap-panic (transfer amount tx-sender recipient none)))

(define-public (batch-transfer (recipients (list 200 principal)) (amounts (list 200 uint)))
    (begin
        (asserts! (is-eq (len recipients) (len amounts)) err-list-length-mismatch)
        (ok (map batch-transfer-step recipients amounts))))

(define-public (cancel-scheduled-transfer (id uint))
    (match (map-get? scheduled-transfers id)
        schedule
        (let ((from (get from schedule)))
            (asserts! (is-eq from tx-sender) err-unauthorized)
            (map-delete scheduled-transfers id)
            (ok true))
        err-schedule-not-found))