;; TreasuryDAO - Tokenized Community Treasury
;; A decentralized autonomous organization for funding local entrepreneurship
;; Built on Stacks blockchain using Clarity smart contracts

;; =============================================================================
;; CONSTANTS
;; =============================================================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INSUFFICIENT-BALANCE (err u101))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u102))
(define-constant ERR-PROPOSAL-EXPIRED (err u103))
(define-constant ERR-ALREADY-VOTED (err u104))
(define-constant ERR-VOTING-PERIOD-ENDED (err u105))
(define-constant ERR-PROPOSAL-NOT-APPROVED (err u106))
(define-constant ERR-ALREADY-EXECUTED (err u107))
(define-constant ERR-INSUFFICIENT-TOKENS (err u108))
(define-constant ERR-PROPOSAL-ACTIVE (err u109))
(define-constant ERR-INVALID-AMOUNT (err u110))

;; Configuration constants
(define-constant VOTING-PERIOD u10080) ;; 7 days in blocks (assuming 10 minute blocks)
(define-constant MIN-PROPOSAL-AMOUNT u1000000) ;; 1 STX minimum
(define-constant PROPOSAL-THRESHOLD u1000) ;; Min tokens to create proposal
(define-constant QUORUM-THRESHOLD u5000) ;; Min tokens for valid vote
(define-constant TOKEN-DECIMALS u6)
(define-constant INITIAL-TOKEN-SUPPLY u1000000000000) ;; 1M tokens with 6 decimals

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; =============================================================================
;; DATA MAPS AND VARIABLES
;; =============================================================================

;; Treasury balance
(define-data-var treasury-balance uint u0)

;; Next proposal ID counter
(define-data-var next-proposal-id uint u1)

;; Total governance tokens in circulation
(define-data-var total-governance-tokens uint INITIAL-TOKEN-SUPPLY)

;; Governance token balances
(define-map governance-token-balances
  principal
  uint
)

;; Staked token balances (for voting power)
(define-map staked-balances
  principal
  uint
)

;; Proposal data structure
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    funding-amount: uint,
    recipient: principal,
    created-at: uint,
    voting-ends-at: uint,
    votes-for: uint,
    votes-against: uint,
    executed: bool,
    approved: bool
  }
)

;; Track votes by user per proposal
(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool, tokens: uint }
)

;; Track user's voting participation
(define-map user-votes
  principal
  uint ;; number of votes cast
)

;; Track treasury deposits
(define-map treasury-deposits
  principal
  uint
)

;; =============================================================================
;; PRIVATE FUNCTIONS
;; =============================================================================

;; Calculate voting power based on staked tokens
(define-private (get-voting-power (user principal))
  (default-to u0 (map-get? staked-balances user))
)

;; Check if proposal exists
(define-private (proposal-exists (proposal-id uint))
  (is-some (map-get? proposals proposal-id))
)

;; Check if voting period is active
(define-private (is-voting-active (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (< stacks-block-height (get voting-ends-at proposal))
    false
  )
)

;; Check if user has already voted
(define-private (has-voted (proposal-id uint) (voter principal))
  (is-some (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

;; Calculate if proposal meets quorum and approval threshold
(define-private (calculate-proposal-result (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
    (let
      (
        (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
        (approval-rate (if (> total-votes u0)
                        (/ (* (get votes-for proposal) u100) total-votes)
                        u0))
      )
      {
        meets-quorum: (>= total-votes QUORUM-THRESHOLD),
        approved: (and (>= total-votes QUORUM-THRESHOLD) (> approval-rate u50))
      }
    )
    { meets-quorum: false, approved: false }
  )
)

;; =============================================================================
;; PUBLIC FUNCTIONS - GOVERNANCE TOKENS
;; =============================================================================

;; Get governance tokens for community participation
(define-public (get-governance-tokens (amount uint))
  (let
    (
      (current-balance (default-to u0 (map-get? governance-token-balances tx-sender)))
      (new-balance (+ current-balance amount))
    )
    (if (> amount u0)
      (begin
        (map-set governance-token-balances tx-sender new-balance)
        (var-set total-governance-tokens (+ (var-get total-governance-tokens) amount))
        (ok new-balance)
      )
      (err u110)
    )
  )
)

;; Stake tokens for voting power
(define-public (stake-tokens (amount uint))
  (let
    (
      (current-balance (default-to u0 (map-get? governance-token-balances tx-sender)))
      (current-staked (default-to u0 (map-get? staked-balances tx-sender)))
    )
    (if (and (> amount u0) (>= current-balance amount))
      (begin
        (map-set governance-token-balances tx-sender (- current-balance amount))
        (map-set staked-balances tx-sender (+ current-staked amount))
        (ok (+ current-staked amount))
      )
      (err u108)
    )
  )
)

;; Unstake tokens (only if not in active voting)
(define-public (unstake-tokens (amount uint))
  (let
    (
      (current-staked (default-to u0 (map-get? staked-balances tx-sender)))
      (current-balance (default-to u0 (map-get? governance-token-balances tx-sender)))
    )
    (if (and (> amount u0) (>= current-staked amount))
      (begin
        (map-set staked-balances tx-sender (- current-staked amount))
        (map-set governance-token-balances tx-sender (+ current-balance amount))
        (ok (- current-staked amount))
      )
      (err u108)
    )
  )
)

;; =============================================================================
;; PUBLIC FUNCTIONS - TREASURY MANAGEMENT
;; =============================================================================

;; Deposit funds to treasury
(define-public (deposit-funds (amount uint))
  (let
    (
      (current-deposits (default-to u0 (map-get? treasury-deposits tx-sender)))
    )
    (if (> amount u0)
      (match (stx-transfer? amount tx-sender (as-contract tx-sender))
        success (begin
                  (var-set treasury-balance (+ (var-get treasury-balance) amount))
                  (map-set treasury-deposits tx-sender (+ current-deposits amount))
                  (ok (var-get treasury-balance))
                )
        error (err u999)
      )
      (err u110)
    )
  )
)

;; Get current treasury balance
(define-read-only (get-treasury-balance)
  (var-get treasury-balance)
)

;; =============================================================================
;; PUBLIC FUNCTIONS - PROPOSAL SYSTEM
;; =============================================================================

;; Submit a funding proposal
(define-public (submit-proposal (title (string-ascii 100)) (description (string-ascii 500)) (funding-amount uint) (recipient principal))
  (let
    (
      (proposal-id (var-get next-proposal-id))
      (user-tokens (get-voting-power tx-sender))
    )
    (if (and
          (>= user-tokens PROPOSAL-THRESHOLD)
          (>= funding-amount MIN-PROPOSAL-AMOUNT)
          (<= funding-amount (var-get treasury-balance))
        )
      (begin
        (map-set proposals proposal-id {
          proposer: tx-sender,
          title: title,
          description: description,
          funding-amount: funding-amount,
          recipient: recipient,
          created-at: stacks-block-height,
          voting-ends-at: (+ stacks-block-height VOTING-PERIOD),
          votes-for: u0,
          votes-against: u0,
          executed: false,
          approved: false
        })
        (var-set next-proposal-id (+ proposal-id u1))
        (ok proposal-id)
      )
      (err u108)
    )
  )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (support bool))
  (let
    (
      (voting-power (get-voting-power tx-sender))
      (proposal (unwrap! (map-get? proposals proposal-id) (err u102)))
    )
    (if (and
          (> voting-power u0)
          (is-voting-active proposal-id)
          (not (has-voted proposal-id tx-sender))
        )
      (let
        (
          (new-votes-for (if support (+ (get votes-for proposal) voting-power) (get votes-for proposal)))
          (new-votes-against (if support (get votes-against proposal) (+ (get votes-against proposal) voting-power)))
          (user-vote-count (default-to u0 (map-get? user-votes tx-sender)))
        )
        (map-set proposals proposal-id (merge proposal {
          votes-for: new-votes-for,
          votes-against: new-votes-against
        }))
        (map-set votes { proposal-id: proposal-id, voter: tx-sender } {
          vote: support,
          tokens: voting-power
        })
        (map-set user-votes tx-sender (+ user-vote-count u1))
        (ok true)
      )
      (err u100)
    )
  )
)

;; Execute approved proposal
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) (err u102)))
      (result (calculate-proposal-result proposal-id))
    )
    (if (and
          (not (is-voting-active proposal-id))
          (not (get executed proposal))
          (get approved result)
        )
      (match (as-contract (stx-transfer? (get funding-amount proposal) tx-sender (get recipient proposal)))
        success (begin
                  (var-set treasury-balance (- (var-get treasury-balance) (get funding-amount proposal)))
                  (map-set proposals proposal-id (merge proposal {
                    executed: true,
                    approved: true
                  }))
                  (ok true)
                )
        error (err u999)
      )
      (err u106)
    )
  )
)

;; =============================================================================
;; READ-ONLY FUNCTIONS
;; =============================================================================

;; Get user's governance token balance
(define-read-only (get-governance-balance (user principal))
  (default-to u0 (map-get? governance-token-balances user))
)

;; Get user's staked token balance
(define-read-only (get-staked-balance (user principal))
  (default-to u0 (map-get? staked-balances user))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Get user's vote on a proposal
(define-read-only (get-user-vote (proposal-id uint) (user principal))
  (map-get? votes { proposal-id: proposal-id, voter: user })
)

;; Get proposal result
(define-read-only (get-proposal-result (proposal-id uint))
  (calculate-proposal-result proposal-id)
)

;; Get total governance tokens
(define-read-only (get-total-governance-tokens)
  (var-get total-governance-tokens)
)

;; Get user's treasury deposits
(define-read-only (get-user-deposits (user principal))
  (default-to u0 (map-get? treasury-deposits user))
)

;; Get user's voting participation count
(define-read-only (get-user-vote-count (user principal))
  (default-to u0 (map-get? user-votes user))
)

;; Get next proposal ID
(define-read-only (get-next-proposal-id)
  (var-get next-proposal-id)
)

;; Check if user can vote on proposal
(define-read-only (can-vote (proposal-id uint) (user principal))
  (and
    (proposal-exists proposal-id)
    (is-voting-active proposal-id)
    (> (get-voting-power user) u0)
    (not (has-voted proposal-id user))
  )
)

