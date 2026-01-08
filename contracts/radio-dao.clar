;; RadioDAO - Smart Radio DAO with Tokenized Listener Participation
;; A decentralized radio station governed by token holders with listener rewards

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-TOKEN-OWNER (err u101))
(define-constant ERR-INSUFFICIENT-BALANCE (err u102))
(define-constant ERR-ALREADY-REGISTERED (err u103))
(define-constant ERR-NOT-REGISTERED (err u104))
(define-constant ERR-INVALID-AMOUNT (err u105))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u106))
(define-constant ERR-VOTING-ENDED (err u107))
(define-constant ERR-ALREADY-VOTED (err u108))
(define-constant ERR-INSUFFICIENT-TOKENS (err u109))
(define-constant ERR-PROPOSAL-ACTIVE (err u110))
(define-constant ERR-INVALID-DURATION (err u111))
(define-constant ERR-ZERO-AMOUNT (err u112))

;; Token Economics Constants
(define-constant TOKEN-NAME "RADIO")
(define-constant TOKEN-SYMBOL "RADIO")
(define-constant TOKEN-URI u"https://radiodao.xyz/token")
(define-constant TOKEN-DECIMALS u6)
(define-constant INITIAL-SUPPLY u1000000000000) ;; 1M tokens with 6 decimals
(define-constant REWARD-PER-HOUR u10000000) ;; 10 tokens with 6 decimals
(define-constant MIN-PROPOSAL-TOKENS u1000000000) ;; 1000 tokens with 6 decimals
(define-constant VOTING-PERIOD u1008) ;; 7 days in blocks (assuming 10min blocks)
(define-constant STAKING-REWARD-RATE u5) ;; 5% annual

;; Data Variables
(define-data-var total-supply uint INITIAL-SUPPLY)
(define-data-var proposal-count uint u0)
(define-data-var next-listener-id uint u1)

;; Token balances and allowances
(define-map token-balances principal uint)
(define-map token-allowances { owner: principal, spender: principal } uint)

;; Listener registry and participation tracking
(define-map listeners principal {
  id: uint,
  registered-at: uint,
  total-listening-time: uint,
  last-activity: uint,
  tokens-earned: uint,
  reputation-score: uint
})

(define-map listener-sessions { listener: principal, session-id: uint } {
  start-block: uint,
  end-block: (optional uint),
  tokens-earned: uint
})

;; Staking system
(define-map staked-balances principal {
  amount: uint,
  staked-at: uint,
  last-reward-claim: uint
})

;; Proposal system
(define-map proposals uint {
  id: uint,
  title: (string-ascii 100),
  description: (string-ascii 500),
  proposer: principal,
  created-at: uint,
  voting-end: uint,
  votes-for: uint,
  votes-against: uint,
  executed: bool,
  proposal-type: (string-ascii 50)
})

(define-map proposal-votes { proposal-id: uint, voter: principal } {
  vote: bool,
  tokens: uint,
  voted-at: uint
})

;; Session tracking
(define-map session-counter principal uint)

;; Private Functions

;; Custom min function since Clarity doesn't have built-in min
(define-private (min-uint (a uint) (b uint))
  (if (<= a b) a b))

;; Calculate time-based rewards
(define-private (calculate-listening-reward (duration uint))
  (/ (* duration REWARD-PER-HOUR) u360)) ;; Assuming ~6 blocks per hour

;; Calculate staking rewards
(define-private (calculate-staking-reward (amount uint) (blocks-staked uint))
  (let (
    (annual-blocks u52560) ;; Approximate blocks per year
    (reward-rate STAKING-REWARD-RATE)
  )
    (/ (* (* amount reward-rate) blocks-staked) (* annual-blocks u100))))

;; Validate proposal type
(define-private (is-valid-proposal-type (proposal-type (string-ascii 50)))
  (or
    (is-eq proposal-type "playlist-change")
    (or
      (is-eq proposal-type "schedule-update")
      (or
        (is-eq proposal-type "reward-adjustment")
        (is-eq proposal-type "governance-change")))))

;; Check if user has enough tokens for proposal
(define-private (has-proposal-threshold (user principal))
  (>= (get-balance user) MIN-PROPOSAL-TOKENS))

;; Public Functions - Token Management

;; SIP-010 Fungible Token Standard Implementation
(define-read-only (get-name)
  (ok TOKEN-NAME))

(define-read-only (get-symbol)
  (ok TOKEN-SYMBOL))

(define-read-only (get-decimals)
  (ok TOKEN-DECIMALS))

(define-read-only (get-balance (who principal))
  (default-to u0 (map-get? token-balances who)))

(define-read-only (get-total-supply)
  (ok (var-get total-supply)))

(define-read-only (get-token-uri)
  (ok (some TOKEN-URI)))

(define-public (transfer (amount uint) (from principal) (to principal) (memo (optional (buff 34))))
  (begin
    (asserts! (or (is-eq from tx-sender) (is-eq from contract-caller)) ERR-NOT-TOKEN-OWNER)
    (asserts! (> amount u0) ERR-ZERO-AMOUNT)
    (asserts! (>= (get-balance from) amount) ERR-INSUFFICIENT-BALANCE)
    
    (map-set token-balances from (- (get-balance from) amount))
    (map-set token-balances to (+ (get-balance to) amount))
    
    (print { type: "transfer", from: from, to: to, amount: amount, memo: memo })
    (ok true)))

;; Listener Management

;; Register as a listener to start earning tokens
(define-public (register-listener)
  (let (
    (listener tx-sender)
    (current-block stacks-block-height)
  )
    (asserts! (is-none (map-get? listeners listener)) ERR-ALREADY-REGISTERED)
    
    (map-set listeners listener {
      id: (var-get next-listener-id),
      registered-at: current-block,
      total-listening-time: u0,
      last-activity: current-block,
      tokens-earned: u0,
      reputation-score: u100
    })
    
    (map-set session-counter listener u0)
    (var-set next-listener-id (+ (var-get next-listener-id) u1))
    
    ;; Award registration bonus
    (map-set token-balances listener (+ (get-balance listener) u50000000)) ;; 50 tokens
    (var-set total-supply (+ (var-get total-supply) u50000000))
    
    (print { type: "listener-registered", listener: listener, bonus: u50000000 })
    (ok true)))

;; Start a listening session
(define-public (start-listening-session)
  (let (
    (listener tx-sender)
    (session-id (+ (default-to u0 (map-get? session-counter listener)) u1))
  )
    (asserts! (is-some (map-get? listeners listener)) ERR-NOT-REGISTERED)
    
    (map-set listener-sessions { listener: listener, session-id: session-id } {
      start-block: stacks-block-height,
      end-block: none,
      tokens-earned: u0
    })
    
    (map-set session-counter listener session-id)
    (ok session-id)))

;; End listening session and claim rewards
(define-public (end-listening-session (session-id uint))
  (let (
    (listener tx-sender)
    (session-key { listener: listener, session-id: session-id })
    (session-data (unwrap! (map-get? listener-sessions session-key) ERR-PROPOSAL-NOT-FOUND))
    (duration (- stacks-block-height (get start-block session-data)))
    (reward (calculate-listening-reward duration))
  )
    (asserts! (is-some (map-get? listeners listener)) ERR-NOT-REGISTERED)
    (asserts! (is-none (get end-block session-data)) ERR-PROPOSAL-ACTIVE)
    
    ;; Update session
    (map-set listener-sessions session-key {
      start-block: (get start-block session-data),
      end-block: (some stacks-block-height),
      tokens-earned: reward
    })
    
    ;; Update listener stats
    (let (
      (listener-data (unwrap! (map-get? listeners listener) ERR-NOT-REGISTERED))
    )
      (map-set listeners listener {
        id: (get id listener-data),
        registered-at: (get registered-at listener-data),
        total-listening-time: (+ (get total-listening-time listener-data) duration),
        last-activity: stacks-block-height,
        tokens-earned: (+ (get tokens-earned listener-data) reward),
        reputation-score: (min-uint u1000 (+ (get reputation-score listener-data) u1))
      }))
    
    ;; Mint reward tokens
    (map-set token-balances listener (+ (get-balance listener) reward))
    (var-set total-supply (+ (var-get total-supply) reward))
    
    (print { type: "session-completed", listener: listener, duration: duration, reward: reward })
    (ok reward)))

;; Staking System

;; Stake tokens to earn additional rewards
(define-public (stake-tokens (amount uint))
  (let (
    (staker tx-sender)
  )
    (asserts! (> amount u0) ERR-ZERO-AMOUNT)
    (asserts! (>= (get-balance staker) amount) ERR-INSUFFICIENT-BALANCE)
    
    (let (
      (existing-stake (default-to { amount: u0, staked-at: u0, last-reward-claim: u0 } 
                                  (map-get? staked-balances staker)))
    )
      (map-set staked-balances staker {
        amount: (+ (get amount existing-stake) amount),
        staked-at: (if (is-eq (get amount existing-stake) u0) stacks-block-height (get staked-at existing-stake)),
        last-reward-claim: stacks-block-height
      })
      
      (map-set token-balances staker (- (get-balance staker) amount))
      
      (print { type: "tokens-staked", staker: staker, amount: amount })
      (ok true))))

;; Unstake tokens
(define-public (unstake-tokens (amount uint))
  (let (
    (staker tx-sender)
    (stake-data (unwrap! (map-get? staked-balances staker) ERR-INSUFFICIENT-BALANCE))
  )
    (asserts! (> amount u0) ERR-ZERO-AMOUNT)
    (asserts! (>= (get amount stake-data) amount) ERR-INSUFFICIENT-BALANCE)
    
    ;; Calculate and pay staking rewards first
    (let (
      (blocks-staked (- stacks-block-height (get last-reward-claim stake-data)))
      (reward (calculate-staking-reward (get amount stake-data) blocks-staked))
    )
      (map-set token-balances staker (+ (+ (get-balance staker) amount) reward))
      (var-set total-supply (+ (var-get total-supply) reward))
      
      (map-set staked-balances staker {
        amount: (- (get amount stake-data) amount),
        staked-at: (get staked-at stake-data),
        last-reward-claim: stacks-block-height
      })
      
      (print { type: "tokens-unstaked", staker: staker, amount: amount, reward: reward })
      (ok { unstaked: amount, reward: reward }))))

;; Governance System

;; Create a new proposal
(define-public (create-proposal (title (string-ascii 100)) 
                               (description (string-ascii 500)) 
                               (proposal-type (string-ascii 50)))
  (let (
    (proposer tx-sender)
    (proposal-id (+ (var-get proposal-count) u1))
  )
    (asserts! (has-proposal-threshold proposer) ERR-INSUFFICIENT-TOKENS)
    (asserts! (is-valid-proposal-type proposal-type) ERR-INVALID-DURATION)
    
    (map-set proposals proposal-id {
      id: proposal-id,
      title: title,
      description: description,
      proposer: proposer,
      created-at: stacks-block-height,
      voting-end: (+ stacks-block-height VOTING-PERIOD),
      votes-for: u0,
      votes-against: u0,
      executed: false,
      proposal-type: proposal-type
    })
    
    (var-set proposal-count proposal-id)
    
    (print { type: "proposal-created", id: proposal-id, proposer: proposer, title: title })
    (ok proposal-id)))

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
  (let (
    (voter tx-sender)
    (voter-tokens (get-balance voter))
    (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
    (vote-key { proposal-id: proposal-id, voter: voter })
  )
    (asserts! (> voter-tokens u0) ERR-INSUFFICIENT-TOKENS)
    (asserts! (<= stacks-block-height (get voting-end proposal)) ERR-VOTING-ENDED)
    (asserts! (is-none (map-get? proposal-votes vote-key)) ERR-ALREADY-VOTED)
    
    ;; Record vote
    (map-set proposal-votes vote-key {
      vote: vote-for,
      tokens: voter-tokens,
      voted-at: stacks-block-height
    })
    
    ;; Update proposal vote counts
    (map-set proposals proposal-id {
      id: (get id proposal),
      title: (get title proposal),
      description: (get description proposal),
      proposer: (get proposer proposal),
      created-at: (get created-at proposal),
      voting-end: (get voting-end proposal),
      votes-for: (if vote-for (+ (get votes-for proposal) voter-tokens) (get votes-for proposal)),
      votes-against: (if vote-for (get votes-against proposal) (+ (get votes-against proposal) voter-tokens)),
      executed: (get executed proposal),
      proposal-type: (get proposal-type proposal)
    })
    
    (print { type: "vote-cast", proposal-id: proposal-id, voter: voter, vote-for: vote-for, tokens: voter-tokens })
    (ok true)))

;; Read-only functions for querying state

(define-read-only (get-listener-info (listener principal))
  (map-get? listeners listener))

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id))

(define-read-only (get-staked-balance (staker principal))
  (map-get? staked-balances staker))

(define-read-only (get-session-info (listener principal) (session-id uint))
  (map-get? listener-sessions { listener: listener, session-id: session-id }))

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? proposal-votes { proposal-id: proposal-id, voter: voter }))

(define-read-only (get-proposal-count)
  (var-get proposal-count))

(define-read-only (get-next-listener-id)
  (var-get next-listener-id))

;; Initialize contract
(begin
  (map-set token-balances CONTRACT-OWNER INITIAL-SUPPLY)
  (print { type: "contract-initialized", initial-supply: INITIAL-SUPPLY }))

