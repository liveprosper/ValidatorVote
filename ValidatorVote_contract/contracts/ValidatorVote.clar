;; title: ValidatorVote
;; version: 1.0.0
;; summary: Stake-weighted voting system for blockchain validator selection and rotation
;; description: A comprehensive system for validator management through commitment bonding,
;;              stake-weighted voting, and slashing-based reputation mechanics.

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-REGISTERED (err u101))
(define-constant ERR-NOT-REGISTERED (err u102))
(define-constant ERR-INSUFFICIENT-STAKE (err u103))
(define-constant ERR-INVALID-AMOUNT (err u104))
(define-constant ERR-ALREADY-VOTED (err u105))
(define-constant ERR-VOTING-ENDED (err u106))
(define-constant ERR-VOTING-NOT-ENDED (err u107))
(define-constant ERR-NO-STAKE (err u108))
(define-constant ERR-SLASHING-FAILED (err u109))
(define-constant ERR-VALIDATOR-ACTIVE (err u110))
(define-constant ERR-NOT-ACTIVE-VALIDATOR (err u111))
(define-constant ERR-COOLDOWN-ACTIVE (err u112))

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MIN-STAKE u1000000) ;; Minimum stake required to be a validator (1 STX in microSTX)
(define-constant MAX-VALIDATORS u21) ;; Maximum number of active validators
(define-constant VOTING-PERIOD u144) ;; Voting period in blocks (~24 hours)
(define-constant SLASH-PERCENTAGE u10) ;; Percentage to slash for violations (10%)
(define-constant COOLDOWN-PERIOD u1008) ;; Cooldown period after unstaking (~7 days)

;; Data variables
(define-data-var total-staked uint u0)
(define-data-var validator-count uint u0)
(define-data-var active-validator-count uint u0)
(define-data-var current-epoch uint u0)
(define-data-var epoch-start-block uint u0)

;; Data maps

;; Validator information
(define-map validators
    principal
    {
        stake: uint,
        reputation-score: uint,
        is-active: bool,
        joined-epoch: uint,
        total-votes-received: uint,
        slash-count: uint,
        last-active-epoch: uint
    }
)

;; Unstaking requests with cooldown
(define-map unstaking-requests
    principal
    {
        amount: uint,
        unlock-block: uint
    }
)

;; Voting records per epoch
(define-map votes
    {voter: principal, epoch: uint}
    {
        voted-for: principal,
        vote-weight: uint,
        block-height: uint
    }
)

;; Epoch results
(define-map epoch-results
    uint
    {
        total-votes: uint,
        ended: bool,
        end-block: uint
    }
)

;; Validator votes received per epoch
(define-map validator-epoch-votes
    {validator: principal, epoch: uint}
    uint
)

;; Read-only functions

;; Get validator information
(define-read-only (get-validator-info (validator principal))
    (map-get? validators validator)
)

;; Get total staked amount
(define-read-only (get-total-staked)
    (var-get total-staked)
)

;; Get current epoch
(define-read-only (get-current-epoch)
    (var-get current-epoch)
)

;; Get validator count
(define-read-only (get-validator-count)
    (var-get validator-count)
)

;; Get active validator count
(define-read-only (get-active-validator-count)
    (var-get active-validator-count)
)

;; Check if voting is active
(define-read-only (is-voting-active)
    (let ((epoch-start (var-get epoch-start-block)))
        (< (- stacks-block-height epoch-start) VOTING-PERIOD)
    )
)

;; Get vote information for a voter in current epoch
(define-read-only (get-vote-info (voter principal) (epoch uint))
    (map-get? votes {voter: voter, epoch: epoch})
)

;; Get validator votes for an epoch
(define-read-only (get-validator-votes (validator principal) (epoch uint))
    (default-to u0 (map-get? validator-epoch-votes {validator: validator, epoch: epoch}))
)

;; Get epoch results
(define-read-only (get-epoch-results (epoch uint))
    (map-get? epoch-results epoch)
)

;; Get unstaking request
(define-read-only (get-unstaking-request (staker principal))
    (map-get? unstaking-requests staker)
)

;; Calculate reputation score (0-100 scale)
(define-read-only (calculate-reputation (validator principal))
    (match (map-get? validators validator)
        validator-data
        (let (
            (slash-count (get slash-count validator-data))
            (base-score u100)
        )
            (if (>= (* slash-count SLASH-PERCENTAGE) base-score)
                u0
                (- base-score (* slash-count SLASH-PERCENTAGE))
            )
        )
        u0
    )
)

;; Public functions

;; Register as a validator with initial stake
(define-public (register-validator (stake-amount uint))
    (let (
        (sender tx-sender)
        (current-epoch-val (var-get current-epoch))
    )
        ;; Validate inputs
        (asserts! (>= stake-amount MIN-STAKE) ERR-INSUFFICIENT-STAKE)
        (asserts! (is-none (map-get? validators sender)) ERR-ALREADY-REGISTERED)

        ;; Create validator record
        (map-set validators sender {
            stake: stake-amount,
            reputation-score: u100,
            is-active: false,
            joined-epoch: current-epoch-val,
            total-votes-received: u0,
            slash-count: u0,
            last-active-epoch: u0
        })

        ;; Update totals
        (var-set total-staked (+ (var-get total-staked) stake-amount))
        (var-set validator-count (+ (var-get validator-count) u1))

        (ok true)
    )
)

;; Add more stake to existing validator
(define-public (add-stake (additional-stake uint))
    (let (
        (sender tx-sender)
        (validator-data (unwrap! (map-get? validators sender) ERR-NOT-REGISTERED))
        (new-stake (+ (get stake validator-data) additional-stake))
    )
        (asserts! (> additional-stake u0) ERR-INVALID-AMOUNT)

        ;; Update validator stake
        (map-set validators sender
            (merge validator-data {stake: new-stake})
        )

        ;; Update total staked
        (var-set total-staked (+ (var-get total-staked) additional-stake))

        (ok true)
    )
)

;; Request to unstake (initiates cooldown period)
(define-public (request-unstake (amount uint))
    (let (
        (sender tx-sender)
        (validator-data (unwrap! (map-get? validators sender) ERR-NOT-REGISTERED))
        (current-stake (get stake validator-data))
    )
        (asserts! (<= amount current-stake) ERR-INSUFFICIENT-STAKE)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (not (get is-active validator-data)) ERR-VALIDATOR-ACTIVE)

        ;; Create unstaking request
        (map-set unstaking-requests sender {
            amount: amount,
            unlock-block: (+ stacks-block-height COOLDOWN-PERIOD)
        })

        (ok true)
    )
)

;; Complete unstaking after cooldown period
(define-public (complete-unstake)
    (let (
        (sender tx-sender)
        (unstake-req (unwrap! (map-get? unstaking-requests sender) ERR-NO-STAKE))
        (validator-data (unwrap! (map-get? validators sender) ERR-NOT-REGISTERED))
        (unlock-block (get unlock-block unstake-req))
        (amount (get amount unstake-req))
        (current-stake (get stake validator-data))
        (new-stake (- current-stake amount))
    )
        ;; Check if cooldown period has passed
        (asserts! (>= stacks-block-height unlock-block) ERR-COOLDOWN-ACTIVE)

        ;; Update validator stake
        (map-set validators sender
            (merge validator-data {stake: new-stake})
        )

        ;; Update total staked
        (var-set total-staked (- (var-get total-staked) amount))

        ;; Remove unstaking request
        (map-delete unstaking-requests sender)

        (ok amount)
    )
)

;; Vote for a validator (stake-weighted)
(define-public (vote-for-validator (validator principal))
    (let (
        (sender tx-sender)
        (current-epoch-val (var-get current-epoch))
        (voter-data (unwrap! (map-get? validators sender) ERR-NOT-REGISTERED))
        (validator-data (unwrap! (map-get? validators validator) ERR-NOT-REGISTERED))
        (vote-weight (get stake voter-data))
        (current-validator-votes (default-to u0 (map-get? validator-epoch-votes {validator: validator, epoch: current-epoch-val})))
    )
        ;; Validate voting conditions
        (asserts! (is-voting-active) ERR-VOTING-ENDED)
        (asserts! (> vote-weight u0) ERR-NO-STAKE)
        (asserts! (is-none (map-get? votes {voter: sender, epoch: current-epoch-val})) ERR-ALREADY-VOTED)

        ;; Record vote
        (map-set votes {voter: sender, epoch: current-epoch-val} {
            voted-for: validator,
            vote-weight: vote-weight,
            block-height: stacks-block-height
        })

        ;; Update validator vote count for this epoch
        (map-set validator-epoch-votes {validator: validator, epoch: current-epoch-val}
            (+ current-validator-votes vote-weight)
        )

        ;; Update validator total votes received
        (map-set validators validator
            (merge validator-data {
                total-votes-received: (+ (get total-votes-received validator-data) vote-weight)
            })
        )

        (ok true)
    )
)

;; End current epoch and start new one (can be called by anyone after voting period)
(define-public (end-epoch)
    (let (
        (current-epoch-val (var-get current-epoch))
        (epoch-start (var-get epoch-start-block))
    )
        ;; Check if voting period has ended
        (asserts! (>= (- stacks-block-height epoch-start) VOTING-PERIOD) ERR-VOTING-NOT-ENDED)

        ;; Record epoch results
        (map-set epoch-results current-epoch-val {
            total-votes: (var-get total-staked),
            ended: true,
            end-block: stacks-block-height
        })

        ;; Start new epoch
        (var-set current-epoch (+ current-epoch-val u1))
        (var-set epoch-start-block stacks-block-height)

        (ok true)
    )
)

;; Activate validator (makes them part of active validator set)
(define-public (activate-validator (validator principal))
    (let (
        (validator-data (unwrap! (map-get? validators validator) ERR-NOT-REGISTERED))
        (current-epoch-val (var-get current-epoch))
    )
        ;; Only contract owner or validator themselves can activate
        (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-eq tx-sender validator)) ERR-NOT-AUTHORIZED)
        (asserts! (not (get is-active validator-data)) ERR-ALREADY-REGISTERED)
        (asserts! (< (var-get active-validator-count) MAX-VALIDATORS) ERR-NOT-AUTHORIZED)

        ;; Activate validator
        (map-set validators validator
            (merge validator-data {
                is-active: true,
                last-active-epoch: current-epoch-val
            })
        )

        ;; Update active validator count
        (var-set active-validator-count (+ (var-get active-validator-count) u1))

        (ok true)
    )
)

;; Deactivate validator
(define-public (deactivate-validator (validator principal))
    (let (
        (validator-data (unwrap! (map-get? validators validator) ERR-NOT-REGISTERED))
    )
        ;; Only contract owner or validator themselves can deactivate
        (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-eq tx-sender validator)) ERR-NOT-AUTHORIZED)
        (asserts! (get is-active validator-data) ERR-NOT-ACTIVE-VALIDATOR)

        ;; Deactivate validator
        (map-set validators validator
            (merge validator-data {is-active: false})
        )

        ;; Update active validator count
        (var-set active-validator-count (- (var-get active-validator-count) u1))

        (ok true)
    )
)

;; Slash a validator for misbehavior (only contract owner)
(define-public (slash-validator (validator principal) (reason (string-ascii 256)))
    (let (
        (validator-data (unwrap! (map-get? validators validator) ERR-NOT-REGISTERED))
        (current-stake (get stake validator-data))
        (slash-amount (/ (* current-stake SLASH-PERCENTAGE) u100))
        (new-stake (- current-stake slash-amount))
        (new-slash-count (+ (get slash-count validator-data) u1))
    )
        ;; Only contract owner can slash
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (> current-stake u0) ERR-NO-STAKE)

        ;; Update validator with slashed stake and increased slash count
        (map-set validators validator
            (merge validator-data {
                stake: new-stake,
                slash-count: new-slash-count,
                is-active: false,
                reputation-score: (calculate-reputation validator)
            })
        )

        ;; Update total staked
        (var-set total-staked (- (var-get total-staked) slash-amount))

        ;; Update active validator count if was active
        (if (get is-active validator-data)
            (var-set active-validator-count (- (var-get active-validator-count) u1))
            true
        )

        (ok slash-amount)
    )
)

;; Initialize the contract (sets up first epoch)
(define-public (initialize)
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (var-get current-epoch) u0) ERR-ALREADY-REGISTERED)

        (var-set current-epoch u1)
        (var-set epoch-start-block stacks-block-height)

        (ok true)
    )
)
