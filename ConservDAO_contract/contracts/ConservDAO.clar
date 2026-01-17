;; title: ConservDAO
;; version: 1.0.0
;; summary: Natural resource protection voting contract
;; description: Community-driven wildlife management decisions and conservation
;;              priority setting via token-weighted governance mechanics

;; traits
;;

;; token definitions
(define-fungible-token conserv-token)

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-VOTED (err u102))
(define-constant ERR-PROPOSAL-EXPIRED (err u103))
(define-constant ERR-PROPOSAL-STILL-ACTIVE (err u104))
(define-constant ERR-INSUFFICIENT-TOKENS (err u105))
(define-constant ERR-INVALID-PROPOSAL (err u106))
(define-constant ERR-PROPOSAL-ALREADY-EXECUTED (err u107))
(define-constant ERR-ZERO-AMOUNT (err u108))
(define-constant ERR-TRANSFER-FAILED (err u109))

;; Proposal categories for conservation priorities
(define-constant CATEGORY-WILDLIFE-PROTECTION u1)
(define-constant CATEGORY-HABITAT-RESTORATION u2)
(define-constant CATEGORY-ANTI-POACHING u3)
(define-constant CATEGORY-RESEARCH-FUNDING u4)
(define-constant CATEGORY-COMMUNITY-EDUCATION u5)

;; Voting duration in blocks (approximately 7 days at ~10 min/block)
(define-constant VOTING-PERIOD u1008)

;; Minimum tokens required to create a proposal
(define-constant MIN-PROPOSAL-THRESHOLD u1000)

;; Quorum percentage (30% of total supply must participate)
(define-constant QUORUM-PERCENTAGE u30)

;; data vars
(define-data-var proposal-count uint u0)
(define-data-var total-supply uint u0)
(define-data-var treasury-balance uint u0)

;; data maps

;; Stores proposal information
(define-map proposals
    { proposal-id: uint }
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        category: uint,
        funding-amount: uint,
        start-block: uint,
        end-block: uint,
        votes-for: uint,
        votes-against: uint,
        executed: bool,
        passed: bool
    }
)

;; Tracks individual votes on proposals
(define-map votes
    { proposal-id: uint, voter: principal }
    { amount: uint, support: bool }
)

;; Tracks member token balances (for governance weight)
(define-map member-info
    { member: principal }
    {
        tokens-locked: uint,
        proposals-created: uint,
        last-vote-block: uint
    }
)

;; Conservation project registry
(define-map conservation-projects
    { project-id: uint }
    {
        name: (string-ascii 100),
        location: (string-ascii 100),
        status: (string-ascii 20),
        funds-allocated: uint,
        proposal-id: uint
    }
)

;; public functions

;; Mint governance tokens to a member
(define-public (mint-tokens (recipient principal) (amount uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-ZERO-AMOUNT)
        (try! (ft-mint? conserv-token amount recipient))
        (var-set total-supply (+ (var-get total-supply) amount))
        (ok amount)
    )
)

;; Transfer tokens between members
(define-public (transfer-tokens (amount uint) (sender principal) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender sender) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-ZERO-AMOUNT)
        (try! (ft-transfer? conserv-token amount sender recipient))
        (ok true)
    )
)

;; Create a new conservation proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (category uint)
    (funding-amount uint))
    (let
        (
            (proposer-balance (ft-get-balance conserv-token tx-sender))
            (new-proposal-id (+ (var-get proposal-count) u1))
            (current-block stacks-block-height)
        )
        ;; Verify proposer has enough tokens
        (asserts! (>= proposer-balance MIN-PROPOSAL-THRESHOLD) ERR-INSUFFICIENT-TOKENS)
        ;; Validate category
        (asserts! (and (>= category u1) (<= category u5)) ERR-INVALID-PROPOSAL)

        ;; Create the proposal
        (map-set proposals
            { proposal-id: new-proposal-id }
            {
                proposer: tx-sender,
                title: title,
                description: description,
                category: category,
                funding-amount: funding-amount,
                start-block: current-block,
                end-block: (+ current-block VOTING-PERIOD),
                votes-for: u0,
                votes-against: u0,
                executed: false,
                passed: false
            }
        )

        ;; Update member info
        (match (map-get? member-info { member: tx-sender })
            existing-info
            (map-set member-info
                { member: tx-sender }
                {
                    tokens-locked: (get tokens-locked existing-info),
                    proposals-created: (+ (get proposals-created existing-info) u1),
                    last-vote-block: (get last-vote-block existing-info)
                }
            )
            (map-set member-info
                { member: tx-sender }
                {
                    tokens-locked: u0,
                    proposals-created: u1,
                    last-vote-block: u0
                }
            )
        )

        ;; Increment proposal counter
        (var-set proposal-count new-proposal-id)
        (ok new-proposal-id)
    )
)

;; Cast a vote on a proposal (token-weighted)
(define-public (vote (proposal-id uint) (support bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
            (voter-balance (ft-get-balance conserv-token tx-sender))
            (current-block stacks-block-height)
        )
        ;; Check voting period is active
        (asserts! (<= current-block (get end-block proposal)) ERR-PROPOSAL-EXPIRED)
        (asserts! (>= current-block (get start-block proposal)) ERR-INVALID-PROPOSAL)

        ;; Ensure voter has tokens
        (asserts! (> voter-balance u0) ERR-INSUFFICIENT-TOKENS)

        ;; Check if already voted
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) ERR-ALREADY-VOTED)

        ;; Record the vote
        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            { amount: voter-balance, support: support }
        )

        ;; Update proposal vote counts
        (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal
                {
                    votes-for: (if support (+ (get votes-for proposal) voter-balance) (get votes-for proposal)),
                    votes-against: (if support (get votes-against proposal) (+ (get votes-against proposal) voter-balance))
                }
            )
        )

        ;; Update member info
        (match (map-get? member-info { member: tx-sender })
            existing-info
            (map-set member-info
                { member: tx-sender }
                (merge existing-info { last-vote-block: current-block })
            )
            (map-set member-info
                { member: tx-sender }
                {
                    tokens-locked: u0,
                    proposals-created: u0,
                    last-vote-block: current-block
                }
            )
        )

        (ok true)
    )
)

;; Execute a passed proposal after voting period ends
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
            (current-block stacks-block-height)
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
            (supply (var-get total-supply))
            (quorum-required (/ (* supply QUORUM-PERCENTAGE) u100))
        )
        ;; Check voting period has ended
        (asserts! (> current-block (get end-block proposal)) ERR-PROPOSAL-STILL-ACTIVE)

        ;; Check proposal hasn't been executed
        (asserts! (not (get executed proposal)) ERR-PROPOSAL-ALREADY-EXECUTED)

        ;; Determine if proposal passed (majority + quorum)
        (let
            (
                (passed (and
                    (> (get votes-for proposal) (get votes-against proposal))
                    (>= total-votes quorum-required)
                ))
            )
            ;; Update proposal status
            (map-set proposals
                { proposal-id: proposal-id }
                (merge proposal
                    {
                        executed: true,
                        passed: passed
                    }
                )
            )

            ;; If passed, create conservation project entry
            (if passed
                (map-set conservation-projects
                    { project-id: proposal-id }
                    {
                        name: (get title proposal),
                        location: "TBD",
                        status: "approved",
                        funds-allocated: (get funding-amount proposal),
                        proposal-id: proposal-id
                    }
                )
                false
            )

            (ok passed)
        )
    )
)

;; Contribute to the conservation treasury
(define-public (contribute-to-treasury (amount uint))
    (begin
        (asserts! (> amount u0) ERR-ZERO-AMOUNT)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (var-set treasury-balance (+ (var-get treasury-balance) amount))
        (ok amount)
    )
)

;; Delegate voting power to another member
(define-public (lock-tokens (amount uint))
    (let
        (
            (current-balance (ft-get-balance conserv-token tx-sender))
        )
        (asserts! (>= current-balance amount) ERR-INSUFFICIENT-TOKENS)
        (asserts! (> amount u0) ERR-ZERO-AMOUNT)

        (match (map-get? member-info { member: tx-sender })
            existing-info
            (map-set member-info
                { member: tx-sender }
                (merge existing-info
                    { tokens-locked: (+ (get tokens-locked existing-info) amount) }
                )
            )
            (map-set member-info
                { member: tx-sender }
                {
                    tokens-locked: amount,
                    proposals-created: u0,
                    last-vote-block: u0
                }
            )
        )
        (ok true)
    )
)

;; Unlock tokens after voting
(define-public (unlock-tokens (amount uint))
    (let
        (
            (member-data (unwrap! (map-get? member-info { member: tx-sender }) ERR-NOT-AUTHORIZED))
            (locked-amount (get tokens-locked member-data))
        )
        (asserts! (>= locked-amount amount) ERR-INSUFFICIENT-TOKENS)
        (asserts! (> amount u0) ERR-ZERO-AMOUNT)

        (map-set member-info
            { member: tx-sender }
            (merge member-data
                { tokens-locked: (- locked-amount amount) }
            )
        )
        (ok true)
    )
)

;; read only functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals { proposal-id: proposal-id })
)

;; Get vote information for a specific voter on a proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get member information
(define-read-only (get-member-info (member principal))
    (map-get? member-info { member: member })
)

;; Get total proposal count
(define-read-only (get-proposal-count)
    (var-get proposal-count)
)

;; Get total token supply
(define-read-only (get-total-supply)
    (var-get total-supply)
)

;; Get treasury balance
(define-read-only (get-treasury-balance)
    (var-get treasury-balance)
)

;; Get token balance for a member
(define-read-only (get-token-balance (member principal))
    (ft-get-balance conserv-token member)
)

;; Check if a proposal is still active for voting
(define-read-only (is-proposal-active (proposal-id uint))
    (match (map-get? proposals { proposal-id: proposal-id })
        proposal
        (let
            (
                (current-block stacks-block-height)
            )
            (and
                (>= current-block (get start-block proposal))
                (<= current-block (get end-block proposal))
                (not (get executed proposal))
            )
        )
        false
    )
)

;; Get voting power of a member (total tokens)
(define-read-only (get-voting-power (member principal))
    (ft-get-balance conserv-token member)
)

;; Get conservation project details
(define-read-only (get-conservation-project (project-id uint))
    (map-get? conservation-projects { project-id: project-id })
)

;; Check if quorum is reached for a proposal
(define-read-only (is-quorum-reached (proposal-id uint))
    (match (map-get? proposals { proposal-id: proposal-id })
        proposal
        (let
            (
                (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
                (supply (var-get total-supply))
                (quorum-required (/ (* supply QUORUM-PERCENTAGE) u100))
            )
            (>= total-votes quorum-required)
        )
        false
    )
)

;; Get proposal category name
(define-read-only (get-category-name (category uint))
    (if (is-eq category CATEGORY-WILDLIFE-PROTECTION)
        "Wildlife Protection"
        (if (is-eq category CATEGORY-HABITAT-RESTORATION)
            "Habitat Restoration"
            (if (is-eq category CATEGORY-ANTI-POACHING)
                "Anti-Poaching"
                (if (is-eq category CATEGORY-RESEARCH-FUNDING)
                    "Research Funding"
                    (if (is-eq category CATEGORY-COMMUNITY-EDUCATION)
                        "Community Education"
                        "Unknown"
                    )
                )
            )
        )
    )
)

;; private functions
;;
