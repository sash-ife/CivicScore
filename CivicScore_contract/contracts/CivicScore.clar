;; title: CivicScore
;; version: 1.0.0
;; summary: Voting behavior reputation oracle analyzing participation consistency, informed voting patterns, and democratic engagement
;; description: A smart contract that tracks and scores civic participation while preserving anonymity through reputation mechanics

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-score (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-parameters (err u105))

;; Score weight constants (out of 100 total)
(define-constant participation-weight u40)
(define-constant informed-voting-weight u35)
(define-constant engagement-weight u25)

;; Minimum and maximum score values
(define-constant min-score u0)
(define-constant max-score u100)

;; data vars
(define-data-var proposal-nonce uint u0)
(define-data-var min-participation-threshold uint u3) ;; Minimum votes to be considered active

;; data maps

;; Anonymized reputation scores - maps commitment hash to score data
(define-map reputation-scores
    principal
    {
        participation-score: uint,
        informed-voting-score: uint,
        engagement-score: uint,
        total-score: uint,
        total-votes: uint,
        streak-count: uint,
        last-vote-height: uint,
        reputation-level: (string-ascii 20)
    }
)

;; Proposal tracking for informed voting analysis
(define-map proposals
    uint
    {
        proposal-id: uint,
        created-at: uint,
        total-votes: uint,
        active: bool,
        proposal-hash: (buff 32)
    }
)

;; Vote records - anonymized vote participation
(define-map vote-records
    {voter: principal, proposal-id: uint}
    {
        voted-at: uint,
        vote-weight: uint,
        informed: bool
    }
)

;; Authorized oracles that can submit vote data
(define-map authorized-oracles principal bool)

;; read only functions

;; Get reputation score for a principal
(define-read-only (get-reputation-score (user principal))
    (ok (map-get? reputation-scores user))
)

;; Get total civic score (weighted average)
(define-read-only (get-total-score (user principal))
    (match (map-get? reputation-scores user)
        score (ok (get total-score score))
        (err err-not-found)
    )
)

;; Get reputation level as string
(define-read-only (get-reputation-level (user principal))
    (match (map-get? reputation-scores user)
        score (ok (get reputation-level score))
        (err err-not-found)
    )
)

;; Get proposal information
(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? proposals proposal-id))
)

;; Check if a user has voted on a proposal
(define-read-only (has-voted (user principal) (proposal-id uint))
    (ok (is-some (map-get? vote-records {voter: user, proposal-id: proposal-id})))
)

;; Get vote record
(define-read-only (get-vote-record (user principal) (proposal-id uint))
    (ok (map-get? vote-records {voter: user, proposal-id: proposal-id}))
)

;; Check if oracle is authorized
(define-read-only (is-authorized-oracle (oracle principal))
    (default-to false (map-get? authorized-oracles oracle))
)

;; Calculate reputation level based on total score
(define-read-only (calculate-reputation-level (score uint))
    (ok (if (>= score u90)
        "Exemplary Citizen"
        (if (>= score u75)
            "Active Participant"
            (if (>= score u50)
                "Engaged Voter"
                (if (>= score u25)
                    "Occasional Voter"
                    "New Participant"
                )
            )
        )
    ))
)

;; public functions

;; Initialize reputation for a new user
(define-public (initialize-reputation)
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-none (map-get? reputation-scores caller)) err-already-exists)
        (ok (map-set reputation-scores caller {
            participation-score: u0,
            informed-voting-score: u0,
            engagement-score: u0,
            total-score: u0,
            total-votes: u0,
            streak-count: u0,
            last-vote-height: u0,
            reputation-level: "New Participant"
        }))
    )
)

;; Create a new proposal (only authorized oracles)
(define-public (create-proposal (proposal-hash (buff 32)))
    (let
        (
            (new-id (+ (var-get proposal-nonce) u1))
        )
        (asserts! (is-authorized-oracle tx-sender) err-unauthorized)
        (var-set proposal-nonce new-id)
        (ok (map-set proposals new-id {
            proposal-id: new-id,
            created-at: stacks-block-height,
            total-votes: u0,
            active: true,
            proposal-hash: proposal-hash
        }))
    )
)

;; Record a vote and update reputation (only authorized oracles)
(define-public (record-vote (user principal) (proposal-id uint) (informed bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (current-rep (default-to
                {
                    participation-score: u0,
                    informed-voting-score: u0,
                    engagement-score: u0,
                    total-score: u0,
                    total-votes: u0,
                    streak-count: u0,
                    last-vote-height: u0,
                    reputation-level: "New Participant"
                }
                (map-get? reputation-scores user)
            ))
        )
        (asserts! (is-authorized-oracle tx-sender) err-unauthorized)
        (asserts! (get active proposal) err-invalid-parameters)
        (asserts! (is-none (map-get? vote-records {voter: user, proposal-id: proposal-id})) err-already-exists)

        ;; Record the vote
        (map-set vote-records
            {voter: user, proposal-id: proposal-id}
            {
                voted-at: stacks-block-height,
                vote-weight: u1,
                informed: informed
            }
        )

        ;; Update proposal vote count
        (map-set proposals proposal-id (merge proposal {total-votes: (+ (get total-votes proposal) u1)}))

        ;; Update user reputation
        (try! (update-reputation-after-vote user informed (get last-vote-height current-rep)))
        (ok true)
    )
)

;; Update reputation scores after a vote
(define-public (update-reputation-after-vote (user principal) (informed bool) (last-vote-height uint))
    (let
        (
            (current-rep (unwrap! (map-get? reputation-scores user) err-not-found))
            (new-total-votes (+ (get total-votes current-rep) u1))

            ;; Calculate if user maintained voting streak (voted within reasonable timeframe)
            (maintained-streak (and (> last-vote-height u0) (< (- stacks-block-height last-vote-height) u1440))) ;; ~10 days assuming 10 min blocks
            (new-streak (if maintained-streak (+ (get streak-count current-rep) u1) u1))

            ;; Calculate new component scores
            (new-participation (calculate-participation-score new-total-votes new-streak))
            (new-informed (calculate-informed-score (get informed-voting-score current-rep) new-total-votes informed))
            (new-engagement (calculate-engagement-score new-streak (get total-votes current-rep)))

            ;; Calculate weighted total score
            (new-total (calculate-weighted-total new-participation new-informed new-engagement))
            (new-level (unwrap-panic (calculate-reputation-level new-total)))
        )
        (asserts! (is-authorized-oracle tx-sender) err-unauthorized)
        (ok (map-set reputation-scores user {
            participation-score: new-participation,
            informed-voting-score: new-informed,
            engagement-score: new-engagement,
            total-score: new-total,
            total-votes: new-total-votes,
            streak-count: new-streak,
            last-vote-height: stacks-block-height,
            reputation-level: new-level
        }))
    )
)

;; Close a proposal (only authorized oracles)
(define-public (close-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
        )
        (asserts! (is-authorized-oracle tx-sender) err-unauthorized)
        (ok (map-set proposals proposal-id (merge proposal {active: false})))
    )
)

;; Add authorized oracle (only contract owner)
(define-public (add-authorized-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-oracles oracle true))
    )
)

;; Remove authorized oracle (only contract owner)
(define-public (remove-authorized-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-delete authorized-oracles oracle))
    )
)

;; Update minimum participation threshold (only contract owner)
(define-public (set-min-participation-threshold (threshold uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set min-participation-threshold threshold))
    )
)

;; private functions

;; Helper function to get minimum of two uints
(define-private (min-uint (a uint) (b uint))
    (if (< a b) a b)
)

;; Calculate participation score based on total votes and streak
(define-private (calculate-participation-score (total-votes uint) (streak uint))
    (let
        (
            (vote-component (min-uint u50 (* total-votes u5))) ;; Up to 50 points for voting
            (streak-component (min-uint u50 (* streak u10))) ;; Up to 50 points for streaks
        )
        (min-uint max-score (+ vote-component streak-component))
    )
)

;; Calculate informed voting score
(define-private (calculate-informed-score (current-score uint) (total-votes uint) (was-informed bool))
    (let
        (
            ;; Running average: (current * (n-1) + new_vote) / n
            (informed-value (if was-informed u100 u0))
            (weighted-current (* current-score (- total-votes u1)))
            (new-total (+ weighted-current informed-value))
        )
        (if (> total-votes u0)
            (/ new-total total-votes)
            u0
        )
    )
)

;; Calculate engagement score based on streak and consistency
(define-private (calculate-engagement-score (streak uint) (total-votes uint))
    (let
        (
            (consistency-bonus (if (> total-votes (var-get min-participation-threshold)) u25 u0))
            (streak-bonus (min-uint u75 (* streak u15)))
        )
        (min-uint max-score (+ consistency-bonus streak-bonus))
    )
)

;; Calculate weighted total score
(define-private (calculate-weighted-total (participation uint) (informed uint) (engagement uint))
    (let
        (
            (participation-component (/ (* participation participation-weight) u100))
            (informed-component (/ (* informed informed-voting-weight) u100))
            (engagement-component (/ (* engagement engagement-weight) u100))
        )
        (+ participation-component (+ informed-component engagement-component))
    )
)

;; Initialize contract owner as authorized oracle
(map-set authorized-oracles contract-owner true)
