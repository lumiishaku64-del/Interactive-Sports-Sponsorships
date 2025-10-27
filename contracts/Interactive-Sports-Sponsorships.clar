;; title: Interactive-Sports-Sponsorships
;; version: 1.0.0
;; summary: Fans stake tokens to support players/teams with performance-based rewards
;; description: Interactive sports sponsorship platform enabling fan staking and performance metrics

(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u401))
(define-constant ERR_NOT_FOUND (err u404))
(define-constant ERR_INSUFFICIENT_BALANCE (err u400))
(define-constant ERR_INVALID_AMOUNT (err u402))
(define-constant ERR_ALREADY_EXISTS (err u409))
(define-constant ERR_EXPIRED (err u410))
(define-constant ERR_NOT_ACTIVE (err u411))
(define-constant ERR_MILESTONE_NOT_UNLOCKED (err u412))
(define-constant MIN_STAKE_AMOUNT u1000000)
(define-constant MAX_STAKE_AMOUNT u100000000)
(define-constant REWARD_MULTIPLIER u150)
(define-constant PERFORMANCE_THRESHOLD u75)
(define-constant MILESTONE_BONUS_MULTIPLIER u200)
(define-constant MILESTONE_LOCK_PERIOD u144)

(define-data-var total-staked uint u0)
(define-data-var total-players uint u0)
(define-data-var season-active bool false)
(define-data-var reward-pool uint u0)

(define-map players 
  { player-id: uint }
  { 
    name: (string-ascii 64),
    team: (string-ascii 32),
    total-staked: uint,
    performance-score: uint,
    active: bool,
    created-at: uint
  }
)

(define-map stakes
  { staker: principal, player-id: uint }
  {
    amount: uint,
    staked-at: uint,
    rewards-claimed: uint,
    active: bool
  }
)

(define-map player-performance
  { player-id: uint, week: uint }
  {
    points: uint,
    assists: uint,
    goals: uint,
    rating: uint,
    updated-at: uint
  }
)

(define-map fan-stats
  { fan: principal }
  {
    total-staked: uint,
    total-rewards: uint,
    active-stakes: uint
  }
)

(define-map team-pools
  { team: (string-ascii 32) }
  {
    total-staked: uint,
    member-count: uint,
    performance-bonus: uint
  }
)

(define-map player-milestones
  { player-id: uint }
  {
    milestone-level: uint,
    total-goals: uint,
    total-assists: uint,
    total-points: uint,
    unlocked-at: uint,
    bonus-active: bool
  }
)

(define-map milestone-claims
  { staker: principal, player-id: uint, milestone-level: uint }
  {
    claimed-at: uint,
    bonus-amount: uint
  }
)

(define-public (initialize-season)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set season-active true)
    (var-set reward-pool u0)
    (ok true)
  )
)

(define-public (register-player (player-id uint) (name (string-ascii 64)) (team (string-ascii 32)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (is-none (map-get? players {player-id: player-id})) ERR_ALREADY_EXISTS)
    (map-set players
      {player-id: player-id}
      {
        name: name,
        team: team,
        total-staked: u0,
        performance-score: u50,
        active: true,
        created-at: stacks-block-height
      }
    )
    (var-set total-players (+ (var-get total-players) u1))
    (ok player-id)
  )
)

(define-public (stake-on-player (player-id uint) (amount uint))
  (let (
    (player-data (unwrap! (map-get? players {player-id: player-id}) ERR_NOT_FOUND))
    (existing-stake (map-get? stakes {staker: tx-sender, player-id: player-id}))
    (current-fan-stats (default-to 
      {total-staked: u0, total-rewards: u0, active-stakes: u0}
      (map-get? fan-stats {fan: tx-sender})
    ))
  )
    (asserts! (var-get season-active) ERR_NOT_ACTIVE)
    (asserts! (get active player-data) ERR_NOT_ACTIVE)
    (asserts! (and (>= amount MIN_STAKE_AMOUNT) (<= amount MAX_STAKE_AMOUNT)) ERR_INVALID_AMOUNT)
    (asserts! (>= (stx-get-balance tx-sender) amount) ERR_INSUFFICIENT_BALANCE)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (match existing-stake
      some-stake (begin
        (map-set stakes
          {staker: tx-sender, player-id: player-id}
          (merge some-stake {
            amount: (+ (get amount some-stake) amount),
            staked-at: stacks-block-height,
            active: true
          })
        )
      )
      (begin
        (map-set stakes
          {staker: tx-sender, player-id: player-id}
          {
            amount: amount,
            staked-at: stacks-block-height,
            rewards-claimed: u0,
            active: true
          }
        )
        (map-set fan-stats
          {fan: tx-sender}
          (merge current-fan-stats {
            active-stakes: (+ (get active-stakes current-fan-stats) u1)
          })
        )
      )
    )
    
    (map-set players
      {player-id: player-id}
      (merge player-data {total-staked: (+ (get total-staked player-data) amount)})
    )
    
    (map-set fan-stats
      {fan: tx-sender}
      (merge current-fan-stats {
        total-staked: (+ (get total-staked current-fan-stats) amount)
      })
    )
    
    (var-set total-staked (+ (var-get total-staked) amount))
    (ok amount)
  )
)

(define-public (update-performance (player-id uint) (week uint) (points uint) (assists uint) (goals uint))
  (let (
    (player-data (unwrap! (map-get? players {player-id: player-id}) ERR_NOT_FOUND))
    (rating (+ (* points u2) (* assists u3) (* goals u5)))
    (current-milestone (default-to
      {milestone-level: u0, total-goals: u0, total-assists: u0, total-points: u0, unlocked-at: u0, bonus-active: false}
      (map-get? player-milestones {player-id: player-id})
    ))
    (new-total-goals (+ (get total-goals current-milestone) goals))
    (new-total-assists (+ (get total-assists current-milestone) assists))
    (new-total-points (+ (get total-points current-milestone) points))
    (current-level (get milestone-level current-milestone))
    (new-level (if (>= new-total-goals (* (+ current-level u1) u10))
      (+ current-level u1)
      current-level
    ))
  )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (get active player-data) ERR_NOT_ACTIVE)
    
    (map-set player-performance
      {player-id: player-id, week: week}
      {
        points: points,
        assists: assists,
        goals: goals,
        rating: rating,
        updated-at: stacks-block-height
      }
    )
    
    (map-set players
      {player-id: player-id}
      (merge player-data {performance-score: rating})
    )
    
    (map-set player-milestones
      {player-id: player-id}
      {
        milestone-level: new-level,
        total-goals: new-total-goals,
        total-assists: new-total-assists,
        total-points: new-total-points,
        unlocked-at: (if (> new-level current-level) stacks-block-height (get unlocked-at current-milestone)),
        bonus-active: (if (> new-level current-level) true (get bonus-active current-milestone))
      }
    )
    
    (ok rating)
  )
)

(define-public (claim-rewards (player-id uint))
  (let (
    (stake-data (unwrap! (map-get? stakes {staker: tx-sender, player-id: player-id}) ERR_NOT_FOUND))
    (player-data (unwrap! (map-get? players {player-id: player-id}) ERR_NOT_FOUND))
    (fan-data (default-to 
      {total-staked: u0, total-rewards: u0, active-stakes: u0}
      (map-get? fan-stats {fan: tx-sender})
    ))
    (performance-score (get performance-score player-data))
    (base-reward (/ (* (get amount stake-data) REWARD_MULTIPLIER) u100))
    (performance-bonus (if (> performance-score PERFORMANCE_THRESHOLD)
      (/ (* base-reward (- performance-score PERFORMANCE_THRESHOLD)) u100)
      u0
    ))
    (total-reward (+ base-reward performance-bonus))
  )
    (asserts! (get active stake-data) ERR_NOT_ACTIVE)
    (asserts! (> performance-score u0) ERR_INVALID_AMOUNT)
    (asserts! (>= (as-contract (stx-get-balance tx-sender)) total-reward) ERR_INSUFFICIENT_BALANCE)
    
    (try! (as-contract (stx-transfer? total-reward tx-sender tx-sender)))
    
    (map-set stakes
      {staker: tx-sender, player-id: player-id}
      (merge stake-data {
        rewards-claimed: (+ (get rewards-claimed stake-data) total-reward)
      })
    )
    
    (map-set fan-stats
      {fan: tx-sender}
      (merge fan-data {
        total-rewards: (+ (get total-rewards fan-data) total-reward)
      })
    )
    
    (ok total-reward)
  )
)

(define-public (unstake (player-id uint))
  (let (
    (stake-data (unwrap! (map-get? stakes {staker: tx-sender, player-id: player-id}) ERR_NOT_FOUND))
    (player-data (unwrap! (map-get? players {player-id: player-id}) ERR_NOT_FOUND))
    (stake-amount (get amount stake-data))
    (fan-data (default-to 
      {total-staked: u0, total-rewards: u0, active-stakes: u0}
      (map-get? fan-stats {fan: tx-sender})
    ))
  )
    (asserts! (get active stake-data) ERR_NOT_ACTIVE)
    (asserts! (>= (as-contract (stx-get-balance tx-sender)) stake-amount) ERR_INSUFFICIENT_BALANCE)
    
    (try! (as-contract (stx-transfer? stake-amount tx-sender tx-sender)))
    
    (map-set stakes
      {staker: tx-sender, player-id: player-id}
      (merge stake-data {active: false})
    )
    
    (map-set players
      {player-id: player-id}
      (merge player-data {
        total-staked: (- (get total-staked player-data) stake-amount)
      })
    )
    
    (map-set fan-stats
      {fan: tx-sender}
      (merge fan-data {
        total-staked: (- (get total-staked fan-data) stake-amount),
        active-stakes: (- (get active-stakes fan-data) u1)
      })
    )
    
    (var-set total-staked (- (var-get total-staked) stake-amount))
    (ok stake-amount)
  )
)

(define-public (deactivate-player (player-id uint))
  (let (
    (player-data (unwrap! (map-get? players {player-id: player-id}) ERR_NOT_FOUND))
  )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-set players
      {player-id: player-id}
      (merge player-data {active: false})
    )
    (ok true)
  )
)

(define-public (end-season)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set season-active false)
    (ok true)
  )
)

(define-read-only (get-player (player-id uint))
  (map-get? players {player-id: player-id})
)

(define-read-only (get-stake (staker principal) (player-id uint))
  (map-get? stakes {staker: staker, player-id: player-id})
)

(define-read-only (get-performance (player-id uint) (week uint))
  (map-get? player-performance {player-id: player-id, week: week})
)

(define-read-only (get-fan-stats (fan principal))
  (map-get? fan-stats {fan: fan})
)

(define-read-only (get-contract-stats)
  {
    total-staked: (var-get total-staked),
    total-players: (var-get total-players),
    season-active: (var-get season-active),
    reward-pool: (var-get reward-pool)
  }
)

(define-read-only (calculate-potential-reward (staker principal) (player-id uint))
  (let (
    (stake-data (unwrap! (map-get? stakes {staker: staker, player-id: player-id}) (err u0)))
    (player-data (unwrap! (map-get? players {player-id: player-id}) (err u0)))
    (performance-score (get performance-score player-data))
    (base-reward (/ (* (get amount stake-data) REWARD_MULTIPLIER) u100))
    (performance-bonus (if (> performance-score PERFORMANCE_THRESHOLD)
      (/ (* base-reward (- performance-score PERFORMANCE_THRESHOLD)) u100)
      u0
    ))
  )
    (ok (+ base-reward performance-bonus))
  )
)

(define-read-only (get-team-pool (team (string-ascii 32)))
  (map-get? team-pools {team: team})
)

(define-read-only (is-season-active)
  (var-get season-active)
)

(define-read-only (get-total-staked)
  (var-get total-staked)
)

(define-read-only (get-player-count)
  (var-get total-players)
)

(define-public (claim-milestone-bonus (player-id uint))
  (let (
    (stake-data (unwrap! (map-get? stakes {staker: tx-sender, player-id: player-id}) ERR_NOT_FOUND))
    (milestone-data (unwrap! (map-get? player-milestones {player-id: player-id}) ERR_NOT_FOUND))
    (current-level (get milestone-level milestone-data))
    (unlocked-at (get unlocked-at milestone-data))
    (bonus-active (get bonus-active milestone-data))
    (blocks-since-unlock (- stacks-block-height unlocked-at))
    (stake-amount (get amount stake-data))
    (bonus-reward (/ (* stake-amount MILESTONE_BONUS_MULTIPLIER) u100))
    (existing-claim (map-get? milestone-claims {staker: tx-sender, player-id: player-id, milestone-level: current-level}))
  )
    (asserts! (get active stake-data) ERR_NOT_ACTIVE)
    (asserts! bonus-active ERR_MILESTONE_NOT_UNLOCKED)
    (asserts! (> current-level u0) ERR_MILESTONE_NOT_UNLOCKED)
    (asserts! (<= blocks-since-unlock MILESTONE_LOCK_PERIOD) ERR_EXPIRED)
    (asserts! (is-none existing-claim) ERR_ALREADY_EXISTS)
    (asserts! (>= (as-contract (stx-get-balance tx-sender)) bonus-reward) ERR_INSUFFICIENT_BALANCE)
    
    (try! (as-contract (stx-transfer? bonus-reward tx-sender tx-sender)))
    
    (map-set milestone-claims
      {staker: tx-sender, player-id: player-id, milestone-level: current-level}
      {
        claimed-at: stacks-block-height,
        bonus-amount: bonus-reward
      }
    )
    
    (ok bonus-reward)
  )
)

(define-read-only (get-player-milestone (player-id uint))
  (map-get? player-milestones {player-id: player-id})
)

(define-read-only (get-milestone-claim (staker principal) (player-id uint) (milestone-level uint))
  (map-get? milestone-claims {staker: staker, player-id: player-id, milestone-level: milestone-level})
)

(define-read-only (check-milestone-eligibility (staker principal) (player-id uint))
  (let (
    (stake-data (map-get? stakes {staker: staker, player-id: player-id}))
    (milestone-data (map-get? player-milestones {player-id: player-id}))
  )
    (match stake-data
      some-stake (match milestone-data
        some-milestone (let (
          (current-level (get milestone-level some-milestone))
          (unlocked-at (get unlocked-at some-milestone))
          (bonus-active (get bonus-active some-milestone))
          (blocks-since-unlock (- stacks-block-height unlocked-at))
          (existing-claim (map-get? milestone-claims {staker: staker, player-id: player-id, milestone-level: current-level}))
        )
          (ok {
            eligible: (and 
              (get active some-stake)
              bonus-active
              (> current-level u0)
              (<= blocks-since-unlock MILESTONE_LOCK_PERIOD)
              (is-none existing-claim)
            ),
            milestone-level: current-level,
            blocks-remaining: (if (> MILESTONE_LOCK_PERIOD blocks-since-unlock) 
              (- MILESTONE_LOCK_PERIOD blocks-since-unlock) 
              u0
            )
          })
        )
        (err u0)
      )
      (err u0)
    )
  )
)
