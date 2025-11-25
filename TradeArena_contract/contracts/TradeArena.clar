;; title: TradeArena
;; version: 1.0.0
;; summary: Real-time trading competitions with payouts for highest returns within risk parameters
;; description: A smart contract for managing trading competitions where participants compete for the highest returns
;;              while staying within defined risk parameters. Winners receive payouts from the prize pool.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_COMPETITION_NOT_FOUND (err u101))
(define-constant ERR_COMPETITION_ALREADY_EXISTS (err u102))
(define-constant ERR_COMPETITION_NOT_ACTIVE (err u103))
(define-constant ERR_COMPETITION_ENDED (err u104))
(define-constant ERR_ALREADY_REGISTERED (err u105))
(define-constant ERR_NOT_REGISTERED (err u106))
(define-constant ERR_INVALID_RETURN (err u107))
(define-constant ERR_RISK_EXCEEDED (err u108))
(define-constant ERR_INVALID_PARAMETERS (err u109))
(define-constant ERR_INSUFFICIENT_PRIZE_POOL (err u110))
(define-constant ERR_TRANSFER_FAILED (err u111))
(define-constant ERR_COMPETITION_ACTIVE (err u112))

;; data vars
;;
(define-data-var competition-nonce uint u0)

;; data maps
;;

;; Competition data structure
(define-map competitions
  uint
  {
    name: (string-ascii 50),
    organizer: principal,
    entry-fee: uint,
    prize-pool: uint,
    start-block: uint,
    end-block: uint,
    max-risk-percentage: uint, ;; Max acceptable risk as percentage (e.g., 20 = 20%)
    is-active: bool,
    is-finalized: bool,
    winner: (optional principal),
    total-participants: uint
  }
)

;; Track participant data for each competition
(define-map participants
  {competition-id: uint, participant: principal}
  {
    entry-block: uint,
    initial-capital: uint,
    current-returns: uint, ;; Returns as percentage * 100 (e.g., 1500 = 15.00%)
    risk-score: uint, ;; Risk score as percentage * 100
    is-disqualified: bool
  }
)

;; Track leaderboard positions
(define-map leaderboard
  {competition-id: uint, participant: principal}
  {
    rank: uint,
    return-percentage: uint
  }
)

;; public functions
;;

;; Create a new trading competition
(define-public (create-competition
    (name (string-ascii 50))
    (entry-fee uint)
    (start-block uint)
    (end-block uint)
    (max-risk-percentage uint))
  (let
    (
      (competition-id (var-get competition-nonce))
    )
    ;; Validate parameters
    (asserts! (> end-block start-block) ERR_INVALID_PARAMETERS)
    (asserts! (> end-block stacks-block-height) ERR_INVALID_PARAMETERS)
    (asserts! (<= max-risk-percentage u100) ERR_INVALID_PARAMETERS)

    ;; Create competition
    (map-set competitions competition-id {
      name: name,
      organizer: tx-sender,
      entry-fee: entry-fee,
      prize-pool: u0,
      start-block: start-block,
      end-block: end-block,
      max-risk-percentage: max-risk-percentage,
      is-active: true,
      is-finalized: false,
      winner: none,
      total-participants: u0
    })

    ;; Increment nonce
    (var-set competition-nonce (+ competition-id u1))
    (ok competition-id)
  )
)

;; Register for a competition
(define-public (register-for-competition (competition-id uint) (initial-capital uint))
  (let
    (
      (competition (unwrap! (map-get? competitions competition-id) ERR_COMPETITION_NOT_FOUND))
      (entry-fee (get entry-fee competition))
    )
    ;; Validate competition state
    (asserts! (get is-active competition) ERR_COMPETITION_NOT_ACTIVE)
    (asserts! (>= stacks-block-height (get start-block competition)) ERR_COMPETITION_NOT_ACTIVE)
    (asserts! (< stacks-block-height (get end-block competition)) ERR_COMPETITION_ENDED)

    ;; Check if already registered
    (asserts! (is-none (map-get? participants {competition-id: competition-id, participant: tx-sender})) ERR_ALREADY_REGISTERED)

    ;; Transfer entry fee to contract
    (if (> entry-fee u0)
      (unwrap! (stx-transfer? entry-fee tx-sender (as-contract tx-sender)) ERR_TRANSFER_FAILED)
      true
    )

    ;; Register participant
    (map-set participants
      {competition-id: competition-id, participant: tx-sender}
      {
        entry-block: stacks-block-height,
        initial-capital: initial-capital,
        current-returns: u0,
        risk-score: u0,
        is-disqualified: false
      }
    )

    ;; Update competition
    (map-set competitions competition-id
      (merge competition {
        prize-pool: (+ (get prize-pool competition) entry-fee),
        total-participants: (+ (get total-participants competition) u1)
      })
    )

    (ok true)
  )
)

;; Submit trading returns (can be called multiple times during competition)
(define-public (submit-returns (competition-id uint) (return-percentage uint) (risk-score uint))
  (let
    (
      (competition (unwrap! (map-get? competitions competition-id) ERR_COMPETITION_NOT_FOUND))
      (participant-data (unwrap! (map-get? participants {competition-id: competition-id, participant: tx-sender}) ERR_NOT_REGISTERED))
    )
    ;; Validate competition state
    (asserts! (get is-active competition) ERR_COMPETITION_NOT_ACTIVE)
    (asserts! (>= stacks-block-height (get start-block competition)) ERR_COMPETITION_NOT_ACTIVE)
    (asserts! (< stacks-block-height (get end-block competition)) ERR_COMPETITION_ENDED)

    ;; Check participant is not disqualified
    (asserts! (not (get is-disqualified participant-data)) ERR_NOT_REGISTERED)

    ;; Validate risk parameters
    (asserts! (<= risk-score (* (get max-risk-percentage competition) u100)) ERR_RISK_EXCEEDED)

    ;; Update participant data
    (map-set participants
      {competition-id: competition-id, participant: tx-sender}
      (merge participant-data {
        current-returns: return-percentage,
        risk-score: risk-score
      })
    )

    ;; Update leaderboard
    (map-set leaderboard
      {competition-id: competition-id, participant: tx-sender}
      {
        rank: u0, ;; Rank is calculated during finalization
        return-percentage: return-percentage
      }
    )

    (ok true)
  )
)

;; Finalize competition and determine winner (called by organizer after end-block)
(define-public (finalize-competition (competition-id uint) (winner principal))
  (let
    (
      (competition (unwrap! (map-get? competitions competition-id) ERR_COMPETITION_NOT_FOUND))
      (winner-data (unwrap! (map-get? participants {competition-id: competition-id, participant: winner}) ERR_NOT_REGISTERED))
      (prize-pool (get prize-pool competition))
    )
    ;; Validate caller is organizer
    (asserts! (is-eq tx-sender (get organizer competition)) ERR_NOT_AUTHORIZED)

    ;; Validate competition state
    (asserts! (get is-active competition) ERR_COMPETITION_NOT_ACTIVE)
    (asserts! (>= stacks-block-height (get end-block competition)) ERR_COMPETITION_ACTIVE)
    (asserts! (not (get is-finalized competition)) ERR_COMPETITION_ENDED)

    ;; Validate winner is not disqualified
    (asserts! (not (get is-disqualified winner-data)) ERR_NOT_REGISTERED)

    ;; Transfer prize pool to winner
    (if (> prize-pool u0)
      (unwrap! (as-contract (stx-transfer? prize-pool tx-sender winner)) ERR_TRANSFER_FAILED)
      true
    )

    ;; Update competition
    (map-set competitions competition-id
      (merge competition {
        is-finalized: true,
        is-active: false,
        winner: (some winner)
      })
    )

    (ok true)
  )
)

;; Disqualify a participant for violating rules (organizer only)
(define-public (disqualify-participant (competition-id uint) (participant principal))
  (let
    (
      (competition (unwrap! (map-get? competitions competition-id) ERR_COMPETITION_NOT_FOUND))
      (participant-data (unwrap! (map-get? participants {competition-id: competition-id, participant: participant}) ERR_NOT_REGISTERED))
    )
    ;; Validate caller is organizer
    (asserts! (is-eq tx-sender (get organizer competition)) ERR_NOT_AUTHORIZED)

    ;; Validate competition is active
    (asserts! (get is-active competition) ERR_COMPETITION_NOT_ACTIVE)

    ;; Disqualify participant
    (map-set participants
      {competition-id: competition-id, participant: participant}
      (merge participant-data {is-disqualified: true})
    )

    (ok true)
  )
)

;; Cancel competition (organizer only, before it ends)
(define-public (cancel-competition (competition-id uint))
  (let
    (
      (competition (unwrap! (map-get? competitions competition-id) ERR_COMPETITION_NOT_FOUND))
    )
    ;; Validate caller is organizer or contract owner
    (asserts! (or (is-eq tx-sender (get organizer competition)) (is-eq tx-sender CONTRACT_OWNER)) ERR_NOT_AUTHORIZED)

    ;; Validate competition is active and not finalized
    (asserts! (get is-active competition) ERR_COMPETITION_NOT_ACTIVE)
    (asserts! (not (get is-finalized competition)) ERR_COMPETITION_ENDED)

    ;; Deactivate competition
    (map-set competitions competition-id
      (merge competition {is-active: false})
    )

    (ok true)
  )
)

;; read only functions
;;

;; Get competition details
(define-read-only (get-competition (competition-id uint))
  (ok (map-get? competitions competition-id))
)

;; Get participant data
(define-read-only (get-participant (competition-id uint) (participant principal))
  (ok (map-get? participants {competition-id: competition-id, participant: participant}))
)

;; Get leaderboard entry
(define-read-only (get-leaderboard-entry (competition-id uint) (participant principal))
  (ok (map-get? leaderboard {competition-id: competition-id, participant: participant}))
)

;; Check if participant is registered
(define-read-only (is-registered (competition-id uint) (participant principal))
  (ok (is-some (map-get? participants {competition-id: competition-id, participant: participant})))
)

;; Get current competition nonce (total competitions created)
(define-read-only (get-competition-count)
  (ok (var-get competition-nonce))
)

;; Get competition status
(define-read-only (get-competition-status (competition-id uint))
  (let
    (
      (competition (unwrap! (map-get? competitions competition-id) ERR_COMPETITION_NOT_FOUND))
    )
    (ok {
      is-active: (get is-active competition),
      is-finalized: (get is-finalized competition),
      has-started: (>= stacks-block-height (get start-block competition)),
      has-ended: (>= stacks-block-height (get end-block competition))
    })
  )
)

;; private functions
;;
