;; title: SportOracle
;; version: 1.0.0
;; summary: Automated sports betting settlement protocol using verified data feeds
;; description: A decentralized oracle system for sports betting that allows oracle operators
;;              to submit verified game results and automatically settle betting pools

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-oracle (err u101))
(define-constant err-already-oracle (err u102))
(define-constant err-game-not-found (err u103))
(define-constant err-game-already-settled (err u104))
(define-constant err-bet-not-found (err u105))
(define-constant err-invalid-outcome (err u106))
(define-constant err-game-already-started (err u107))
(define-constant err-insufficient-funds (err u108))
(define-constant err-minimum-bet (err u109))
(define-constant err-game-not-settled (err u110))
(define-constant err-already-claimed (err u111))
(define-constant err-no-winnings (err u112))

(define-constant min-bet-amount u1000000) ;; 1 STX minimum bet

;; data vars
;;
(define-data-var game-nonce uint u0)
(define-data-var platform-fee-percent uint u2) ;; 2% platform fee

;; data maps
;;

;; Oracle management
(define-map oracles principal bool)

;; Game data structure
;; outcome: 0 = not settled, 1 = team1 wins, 2 = team2 wins, 3 = draw
(define-map games
    uint
    {
        team1: (string-ascii 50),
        team2: (string-ascii 50),
        game-time: uint,
        outcome: uint,
        settled: bool,
        settled-by: (optional principal),
        settled-at: (optional uint),
        total-pool: uint,
        team1-pool: uint,
        team2-pool: uint,
        draw-pool: uint
    }
)

;; User bets
(define-map bets
    {game-id: uint, bettor: principal}
    {
        amount: uint,
        prediction: uint,
        claimed: bool
    }
)

;; Track user's games for easier lookup
(define-map user-game-ids principal (list 200 uint))

;; public functions
;;

;; Owner functions

(define-public (add-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none (map-get? oracles oracle)) err-already-oracle)
        (ok (map-set oracles oracle true))
    )
)

(define-public (remove-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-delete oracles oracle))
    )
)

(define-public (set-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set platform-fee-percent new-fee))
    )
)

;; Oracle functions

(define-public (create-game (team1 (string-ascii 50)) (team2 (string-ascii 50)) (game-time uint))
    (let
        (
            (game-id (var-get game-nonce))
        )
        (asserts! (is-oracle-or-owner tx-sender) err-not-oracle)
        (map-set games game-id
            {
                team1: team1,
                team2: team2,
                game-time: game-time,
                outcome: u0,
                settled: false,
                settled-by: none,
                settled-at: none,
                total-pool: u0,
                team1-pool: u0,
                team2-pool: u0,
                draw-pool: u0
            }
        )
        (var-set game-nonce (+ game-id u1))
        (ok game-id)
    )
)

(define-public (settle-game (game-id uint) (outcome uint))
    (let
        (
            (game (unwrap! (map-get? games game-id) err-game-not-found))
        )
        (asserts! (is-oracle-or-owner tx-sender) err-not-oracle)
        (asserts! (not (get settled game)) err-game-already-settled)
        (asserts! (or (is-eq outcome u1) (is-eq outcome u2) (is-eq outcome u3)) err-invalid-outcome)

        (ok (map-set games game-id
            (merge game {
                outcome: outcome,
                settled: true,
                settled-by: (some tx-sender),
                settled-at: (some stacks-block-height)
            })
        ))
    )
)

;; User functions

(define-public (place-bet (game-id uint) (prediction uint) (amount uint))
    (let
        (
            (game (unwrap! (map-get? games game-id) err-game-not-found))
            (existing-bet (map-get? bets {game-id: game-id, bettor: tx-sender}))
        )
        (asserts! (>= amount min-bet-amount) err-minimum-bet)
        (asserts! (not (get settled game)) err-game-already-started)
        (asserts! (or (is-eq prediction u1) (is-eq prediction u2) (is-eq prediction u3)) err-invalid-outcome)

        ;; Transfer STX to contract
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

        ;; Update or create bet
        (match existing-bet
            prev-bet
            ;; Update existing bet
            (begin
                (map-set bets {game-id: game-id, bettor: tx-sender}
                    {
                        amount: (+ (get amount prev-bet) amount),
                        prediction: prediction,
                        claimed: false
                    }
                )
                (update-game-pools game-id prediction amount game)
            )
            ;; Create new bet
            (begin
                (map-set bets {game-id: game-id, bettor: tx-sender}
                    {
                        amount: amount,
                        prediction: prediction,
                        claimed: false
                    }
                )
                (update-game-pools game-id prediction amount game)
                (add-game-to-user game-id tx-sender)
            )
        )
        (ok true)
    )
)

(define-public (claim-winnings (game-id uint))
    (let
        (
            (game (unwrap! (map-get? games game-id) err-game-not-found))
            (bet (unwrap! (map-get? bets {game-id: game-id, bettor: tx-sender}) err-bet-not-found))
            (winnings (calculate-winnings game-id tx-sender))
        )
        (asserts! (get settled game) err-game-not-settled)
        (asserts! (not (get claimed bet)) err-already-claimed)
        (asserts! (> winnings u0) err-no-winnings)

        ;; Mark as claimed
        (map-set bets {game-id: game-id, bettor: tx-sender}
            (merge bet {claimed: true})
        )

        ;; Transfer winnings
        (try! (as-contract (stx-transfer? winnings tx-sender contract-caller)))
        (ok winnings)
    )
)

;; read only functions
;;

(define-read-only (is-oracle (address principal))
    (default-to false (map-get? oracles address))
)

(define-read-only (is-oracle-or-owner (address principal))
    (or (is-eq address contract-owner) (is-oracle address))
)

(define-read-only (get-game (game-id uint))
    (map-get? games game-id)
)

(define-read-only (get-bet (game-id uint) (bettor principal))
    (map-get? bets {game-id: game-id, bettor: bettor})
)

(define-read-only (get-platform-fee)
    (var-get platform-fee-percent)
)

(define-read-only (get-game-nonce)
    (var-get game-nonce)
)

(define-read-only (get-user-games (user principal))
    (default-to (list) (map-get? user-game-ids user))
)

(define-read-only (calculate-winnings (game-id uint) (bettor principal))
    (let
        (
            (game (unwrap! (map-get? games game-id) u0))
            (bet (unwrap! (map-get? bets {game-id: game-id, bettor: bettor}) u0))
            (outcome (get outcome game))
            (prediction (get prediction bet))
            (bet-amount (get amount bet))
            (total-pool (get total-pool game))
            (winning-pool (get-winning-pool game outcome))
        )
        (if (and (get settled game) (is-eq prediction outcome) (> winning-pool u0))
            (let
                (
                    (gross-winnings (/ (* bet-amount total-pool) winning-pool))
                    (platform-fee (/ (* gross-winnings (var-get platform-fee-percent)) u100))
                    (net-winnings (- gross-winnings platform-fee))
                )
                net-winnings
            )
            u0
        )
    )
)

;; private functions
;;

(define-private (update-game-pools (game-id uint) (prediction uint) (amount uint) (game {team1: (string-ascii 50), team2: (string-ascii 50), game-time: uint, outcome: uint, settled: bool, settled-by: (optional principal), settled-at: (optional uint), total-pool: uint, team1-pool: uint, team2-pool: uint, draw-pool: uint}))
    (map-set games game-id
        (merge game {
            total-pool: (+ (get total-pool game) amount),
            team1-pool: (if (is-eq prediction u1) (+ (get team1-pool game) amount) (get team1-pool game)),
            team2-pool: (if (is-eq prediction u2) (+ (get team2-pool game) amount) (get team2-pool game)),
            draw-pool: (if (is-eq prediction u3) (+ (get draw-pool game) amount) (get draw-pool game))
        })
    )
)

(define-private (get-winning-pool (game {team1: (string-ascii 50), team2: (string-ascii 50), game-time: uint, outcome: uint, settled: bool, settled-by: (optional principal), settled-at: (optional uint), total-pool: uint, team1-pool: uint, team2-pool: uint, draw-pool: uint}) (outcome uint))
    (if (is-eq outcome u1)
        (get team1-pool game)
        (if (is-eq outcome u2)
            (get team2-pool game)
            (get draw-pool game)
        )
    )
)

(define-private (add-game-to-user (game-id uint) (user principal))
    (let
        (
            (current-games (default-to (list) (map-get? user-game-ids user)))
        )
        (map-set user-game-ids user (unwrap-panic (as-max-len? (append current-games game-id) u200)))
    )
)
