;; ProofStake Smart Contract
;; A staking contract that allows users to stake STX and earn rewards

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-AUTHORIZED (err u101))
(define-constant ERR-INSUFFICIENT-BALANCE (err u102))
(define-constant ERR-NO-STAKE-FOUND (err u103))
(define-constant ERR-STAKE-LOCKED (err u104))
(define-constant ERR-INVALID-AMOUNT (err u105))
(define-constant ERR-POOL-EMPTY (err u106))

;; Minimum stake amount (1 STX)
(define-constant MIN-STAKE-AMOUNT u1000000)

;; Lock period in blocks (approximately 1 week = 1008 blocks)
(define-constant LOCK-PERIOD u1008)

;; Reward rate per block (0.1% per 1008 blocks)
(define-constant REWARD-RATE u1000)

;; Data Variables
(define-data-var total-staked uint u0)
(define-data-var reward-pool uint u0)
(define-data-var contract-active bool true)

;; Data Maps
(define-map stakes
  principal
  {
    amount: uint,
    start-block: uint,
    last-claim-block: uint
  }
)

(define-map user-rewards
  principal
  uint
)

;; Private Functions

;; Calculate rewards for a user based on their stake
(define-private (calculate-rewards (user principal))
  (match (map-get? stakes user)
    stake-info
    (let
      (
        (blocks-staked (- stacks-block-height (get last-claim-block stake-info)))
        (stake-amount (get amount stake-info))
        (reward-amount (/ (* stake-amount blocks-staked REWARD-RATE) u1000000))
      )
      reward-amount
    )
    u0
  )
)

;; Update user rewards
(define-private (update-user-rewards (user principal))
  (let
    (
      (current-rewards (default-to u0 (map-get? user-rewards user)))
      (new-rewards (calculate-rewards user))
      (total-rewards (+ current-rewards new-rewards))
    )
    (map-set user-rewards user total-rewards)
    (match (map-get? stakes user)
      stake-info
      (begin
        (map-set stakes user
          (merge stake-info { last-claim-block: stacks-block-height })
        )
        total-rewards
      )
      total-rewards
    )
  )
)

;; Public Functions

;; Initialize the contract (only owner)
(define-public (initialize-contract (initial-reward-pool uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
    (var-set reward-pool initial-reward-pool)
    (ok true)
  )
)

;; Stake STX tokens
(define-public (stake (amount uint))
  (let
    (
      (existing-stake (map-get? stakes tx-sender))
    )
    (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
    (asserts! (>= amount MIN-STAKE-AMOUNT) ERR-INVALID-AMOUNT)
    
    ;; Transfer STX from user to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update user rewards if they have existing stake
    (match existing-stake
      stake-info
      (begin
        (update-user-rewards tx-sender)
        (map-set stakes tx-sender
          {
            amount: (+ (get amount stake-info) amount),
            start-block: (get start-block stake-info),
            last-claim-block: stacks-block-height
          }
        )
      )
      ;; New stake
      (map-set stakes tx-sender
        {
          amount: amount,
          start-block: stacks-block-height,
          last-claim-block: stacks-block-height
        }
      )
    )
    
    ;; Update total staked
    (var-set total-staked (+ (var-get total-staked) amount))
    
    (ok amount)
  )
)

;; Unstake STX tokens
(define-public (unstake (amount uint))
  (let
    (
      (stake-info (unwrap! (map-get? stakes tx-sender) ERR-NO-STAKE-FOUND))
      (staked-amount (get amount stake-info))
      (stake-start (get start-block stake-info))
    )
    (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
    (asserts! (>= staked-amount amount) ERR-INSUFFICIENT-BALANCE)
    (asserts! (>= stacks-block-height (+ stake-start LOCK-PERIOD)) ERR-STAKE-LOCKED)
    
    ;; Update user rewards before unstaking
    (update-user-rewards tx-sender)
    
    ;; Update or remove stake
    (if (is-eq staked-amount amount)
      (map-delete stakes tx-sender)
      (map-set stakes tx-sender
        (merge stake-info 
          { 
            amount: (- staked-amount amount),
            last-claim-block: stacks-block-height
          }
        )
      )
    )
    
    ;; Update total staked
    (var-set total-staked (- (var-get total-staked) amount))
    
    ;; Transfer STX back to user
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
    
    (ok amount)
  )
)

;; Claim rewards
(define-public (claim-rewards)
  (let
    (
      (current-rewards (default-to u0 (map-get? user-rewards tx-sender)))
      (new-rewards (calculate-rewards tx-sender))
      (total-rewards (+ current-rewards new-rewards))
      (available-pool (var-get reward-pool))
    )
    (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
    (asserts! (> total-rewards u0) ERR-INSUFFICIENT-BALANCE)
    (asserts! (>= available-pool total-rewards) ERR-POOL-EMPTY)
    
    ;; Update user rewards and reset to 0
    (map-set user-rewards tx-sender u0)
    
    ;; Update last claim block
    (match (map-get? stakes tx-sender)
      stake-info
      (map-set stakes tx-sender
        (merge stake-info { last-claim-block: stacks-block-height })
      )
      true
    )
    
    ;; Update reward pool
    (var-set reward-pool (- available-pool total-rewards))
    
    ;; Transfer rewards to user
    (try! (as-contract (stx-transfer? total-rewards tx-sender tx-sender)))
    
    (ok total-rewards)
  )
)

;; Add funds to reward pool (only owner)
(define-public (add-to-reward-pool (amount uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set reward-pool (+ (var-get reward-pool) amount))
    (ok amount)
  )
)

;; Emergency pause (only owner)
(define-public (toggle-contract-status)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
    (var-set contract-active (not (var-get contract-active)))
    (ok (var-get contract-active))
  )
)

;; Read-only Functions

;; Get user stake information
(define-read-only (get-stake-info (user principal))
  (map-get? stakes user)
)

;; Get user rewards (including pending)
(define-read-only (get-user-rewards (user principal))
  (let
    (
      (current-rewards (default-to u0 (map-get? user-rewards user)))
      (pending-rewards (calculate-rewards user))
    )
    (+ current-rewards pending-rewards)
  )
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-staked: (var-get total-staked),
    reward-pool: (var-get reward-pool),
    contract-active: (var-get contract-active),
    min-stake-amount: MIN-STAKE-AMOUNT,
    lock-period: LOCK-PERIOD
  }
)

;; Get total staked amount
(define-read-only (get-total-staked)
  (var-get total-staked)
)

;; Get reward pool balance
(define-read-only (get-reward-pool)
  (var-get reward-pool)
)

;; Check if contract is active
(define-read-only (is-contract-active)
  (var-get contract-active)
)