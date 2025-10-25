;; title: HedgeVault
;; version: 1.0.0
;; summary: Multi-signature investment fund contract
;; description: Investment fund requiring approval from multiple fund managers for withdrawals and key operations

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-manager (err u101))
(define-constant err-already-manager (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-proposal-not-found (err u104))
(define-constant err-already-approved (err u105))
(define-constant err-proposal-not-approved (err u106))
(define-constant err-proposal-expired (err u107))
(define-constant err-invalid-amount (err u108))
(define-constant err-not-investor (err u109))
(define-constant err-proposal-executed (err u110))

;; Minimum number of approvals required for proposals
(define-constant min-approvals u2)

;; Proposal expiration time (blocks)
(define-constant proposal-expiration u144) ;; ~24 hours

;; Data Variables
(define-data-var fund-manager-count uint u0)
(define-data-var total-fund-balance uint u0)
(define-data-var proposal-nonce uint u0)

;; Data Maps
(define-map fund-managers principal bool)
(define-map investor-balances principal uint)

(define-map proposals
    uint
    {
        proposer: principal,
        proposal-type: (string-ascii 20),
        recipient: principal,
        amount: uint,
        approvals: uint,
        executed: bool,
        created-at: uint
    }
)

(define-map proposal-approvals
    { proposal-id: uint, approver: principal }
    bool
)

;; Private Functions

(define-private (is-fund-manager (account principal))
    (default-to false (map-get? fund-managers account))
)

(define-private (is-proposal-expired (created-at uint))
    (> stacks-block-height (+ created-at proposal-expiration))
)

;; Public Functions - Manager Management

(define-public (add-fund-manager (new-manager principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (not (is-fund-manager new-manager)) err-already-manager)
        (map-set fund-managers new-manager true)
        (var-set fund-manager-count (+ (var-get fund-manager-count) u1))
        (ok true)
    )
)

(define-public (remove-fund-manager (manager principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-fund-manager manager) err-not-manager)
        (map-delete fund-managers manager)
        (var-set fund-manager-count (- (var-get fund-manager-count) u1))
        (ok true)
    )
)

;; Public Functions - Investor Operations

(define-public (deposit (amount uint))
    (begin
        (asserts! (> amount u0) err-invalid-amount)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (let
            (
                (current-balance (default-to u0 (map-get? investor-balances tx-sender)))
            )
            (map-set investor-balances tx-sender (+ current-balance amount))
            (var-set total-fund-balance (+ (var-get total-fund-balance) amount))
            (ok true)
        )
    )
)

(define-public (create-withdrawal-proposal (amount uint))
    (let
        (
            (investor-balance (default-to u0 (map-get? investor-balances tx-sender)))
            (new-proposal-id (var-get proposal-nonce))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (>= investor-balance amount) err-insufficient-balance)

        (map-set proposals new-proposal-id {
            proposer: tx-sender,
            proposal-type: "withdrawal",
            recipient: tx-sender,
            amount: amount,
            approvals: u0,
            executed: false,
            created-at: stacks-block-height
        })

        (var-set proposal-nonce (+ new-proposal-id u1))
        (ok new-proposal-id)
    )
)

;; Public Functions - Fund Operations

(define-public (create-investment-proposal (recipient principal) (amount uint))
    (let
        (
            (new-proposal-id (var-get proposal-nonce))
        )
        (asserts! (is-fund-manager tx-sender) err-not-manager)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (<= amount (var-get total-fund-balance)) err-insufficient-balance)

        (map-set proposals new-proposal-id {
            proposer: tx-sender,
            proposal-type: "investment",
            recipient: recipient,
            amount: amount,
            approvals: u0,
            executed: false,
            created-at: stacks-block-height
        })

        (var-set proposal-nonce (+ new-proposal-id u1))
        (ok new-proposal-id)
    )
)

(define-public (approve-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (has-approved (default-to false (map-get? proposal-approvals { proposal-id: proposal-id, approver: tx-sender })))
        )
        (asserts! (is-fund-manager tx-sender) err-not-manager)
        (asserts! (not has-approved) err-already-approved)
        (asserts! (not (get executed proposal)) err-proposal-executed)
        (asserts! (not (is-proposal-expired (get created-at proposal))) err-proposal-expired)

        (map-set proposal-approvals { proposal-id: proposal-id, approver: tx-sender } true)
        (map-set proposals proposal-id (merge proposal { approvals: (+ (get approvals proposal) u1) }))

        (ok true)
    )
)

(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (proposal-type (get proposal-type proposal))
            (recipient (get recipient proposal))
            (amount (get amount proposal))
        )
        (asserts! (is-fund-manager tx-sender) err-not-manager)
        (asserts! (not (get executed proposal)) err-proposal-executed)
        (asserts! (>= (get approvals proposal) min-approvals) err-proposal-not-approved)
        (asserts! (not (is-proposal-expired (get created-at proposal))) err-proposal-expired)

        (map-set proposals proposal-id (merge proposal { executed: true }))

        (if (is-eq proposal-type "withdrawal")
            (begin
                (let
                    (
                        (investor-balance (default-to u0 (map-get? investor-balances recipient)))
                    )
                    (asserts! (>= investor-balance amount) err-insufficient-balance)
                    (try! (as-contract (stx-transfer? amount tx-sender recipient)))
                    (map-set investor-balances recipient (- investor-balance amount))
                    (var-set total-fund-balance (- (var-get total-fund-balance) amount))
                    (ok true)
                )
            )
            (begin
                ;; Investment proposal
                (try! (as-contract (stx-transfer? amount tx-sender recipient)))
                (ok true)
            )
        )
    )
)

;; Read-Only Functions

(define-read-only (get-fund-balance)
    (ok (var-get total-fund-balance))
)

(define-read-only (get-investor-balance (investor principal))
    (ok (default-to u0 (map-get? investor-balances investor)))
)

(define-read-only (check-is-fund-manager (account principal))
    (ok (is-fund-manager account))
)

(define-read-only (get-fund-manager-count)
    (ok (var-get fund-manager-count))
)

(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? proposals proposal-id))
)

(define-read-only (get-proposal-approval (proposal-id uint) (approver principal))
    (ok (default-to false (map-get? proposal-approvals { proposal-id: proposal-id, approver: approver })))
)

(define-read-only (get-next-proposal-id)
    (ok (var-get proposal-nonce))
)

;; Initialize contract owner as first fund manager
(map-set fund-managers contract-owner true)
(var-set fund-manager-count u1)
