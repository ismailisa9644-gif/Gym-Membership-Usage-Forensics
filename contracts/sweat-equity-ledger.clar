;; Sweat Equity Ledger
;; On-chain record of earned repetitions and workout efforts
;; Transparent tracking with immutable proof of work completed

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-reps (err u202))
(define-constant err-invalid-weight (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-invalid-exercise (err u205))

;; Data Variables
(define-data-var total-reps uint u0)
(define-data-var total-workouts uint u0)
(define-data-var contract-active bool true)
(define-data-var next-workout-id uint u1)

;; Data Maps
;; Track individual workout entries
(define-map workouts
  { user: principal, workout-id: uint }
  {
    exercise: (string-ascii 50),
    reps: uint,
    weight: uint,
    sets: uint,
    timestamp: uint,
    notes: (string-utf8 200),
    verified: bool
  }
)

;; Track user workout statistics
(define-map user-workout-stats
  { user: principal }
  {
    total-reps: uint,
    total-workouts: uint,
    total-weight-moved: uint,
    last-workout: uint,
    personal-records: uint
  }
)

;; Track exercise-specific personal records
(define-map personal-records
  { user: principal, exercise: (string-ascii 50) }
  {
    max-weight: uint,
    max-reps: uint,
    date-achieved: uint
  }
)

;; Track user workout count
(define-map user-workout-count
  { user: principal }
  { count: uint }
)

;; Track exercise leaderboard
(define-map exercise-leaderboard
  { exercise: (string-ascii 50) }
  {
    top-user: principal,
    top-weight: uint,
    top-reps: uint
  }
)

;; Read-only functions
(define-read-only (get-workout (user principal) (workout-id uint))
  (map-get? workouts { user: user, workout-id: workout-id })
)

(define-read-only (get-user-stats (user principal))
  (map-get? user-workout-stats { user: user })
)

(define-read-only (get-personal-record (user principal) (exercise (string-ascii 50)))
  (map-get? personal-records { user: user, exercise: exercise })
)

(define-read-only (get-user-workout-count (user principal))
  (default-to
    { count: u0 }
    (map-get? user-workout-count { user: user })
  )
)

(define-read-only (get-total-reps)
  (var-get total-reps)
)

(define-read-only (get-total-workouts)
  (var-get total-workouts)
)

(define-read-only (get-contract-status)
  (var-get contract-active)
)

(define-read-only (get-exercise-leader (exercise (string-ascii 50)))
  (map-get? exercise-leaderboard { exercise: exercise })
)

(define-read-only (calculate-volume (weight uint) (reps uint) (sets uint))
  (* (* weight reps) sets)
)

;; Private functions
(define-private (update-user-stats (user principal) (reps uint) (weight uint) (sets uint) (timestamp uint))
  (let
    (
      (current-stats (default-to
        { total-reps: u0, total-workouts: u0, total-weight-moved: u0, last-workout: u0, personal-records: u0 }
        (map-get? user-workout-stats { user: user })
      ))
      (volume (calculate-volume weight reps sets))
      (new-total-reps (+ (get total-reps current-stats) (* reps sets)))
      (new-total-workouts (+ (get total-workouts current-stats) u1))
      (new-total-weight (+ (get total-weight-moved current-stats) volume))
    )
    (map-set user-workout-stats
      { user: user }
      {
        total-reps: new-total-reps,
        total-workouts: new-total-workouts,
        total-weight-moved: new-total-weight,
        last-workout: timestamp,
        personal-records: (get personal-records current-stats)
      }
    )
  )
)

(define-private (update-personal-record (user principal) (exercise (string-ascii 50)) (weight uint) (reps uint) (timestamp uint))
  (let
    (
      (current-pr (map-get? personal-records { user: user, exercise: exercise }))
    )
    (match current-pr
      pr-data
        (if (or (> weight (get max-weight pr-data)) (> reps (get max-reps pr-data)))
          (begin
            (map-set personal-records
              { user: user, exercise: exercise }
              {
                max-weight: (if (> weight (get max-weight pr-data)) weight (get max-weight pr-data)),
                max-reps: (if (> reps (get max-reps pr-data)) reps (get max-reps pr-data)),
                date-achieved: timestamp
              }
            )
            true
          )
          false
        )
      ;; No existing PR, create new one
      (begin
        (map-set personal-records
          { user: user, exercise: exercise }
          {
            max-weight: weight,
            max-reps: reps,
            date-achieved: timestamp
          }
        )
        true
      )
    )
  )
)

(define-private (update-leaderboard (user principal) (exercise (string-ascii 50)) (weight uint) (reps uint))
  (let
    (
      (current-leader (map-get? exercise-leaderboard { exercise: exercise }))
    )
    (match current-leader
      leader-data
        (if (> weight (get top-weight leader-data))
          (map-set exercise-leaderboard
            { exercise: exercise }
            {
              top-user: user,
              top-weight: weight,
              top-reps: reps
            }
          )
          true
        )
      ;; No existing leader, set current user
      (map-set exercise-leaderboard
        { exercise: exercise }
        {
          top-user: user,
          top-weight: weight,
          top-reps: reps
        }
      )
    )
  )
)

;; Public functions
(define-public (log-workout (exercise (string-ascii 50)) (reps uint) (weight uint) (sets uint) (notes (string-utf8 200)))
  (let
    (
      (user tx-sender)
      (timestamp stacks-block-height)
      (user-count (get count (get-user-workout-count user)))
      (new-count (+ user-count u1))
    )
    (asserts! (var-get contract-active) err-unauthorized)
    (asserts! (> reps u0) err-invalid-reps)
    (asserts! (> sets u0) err-invalid-reps)
    
    ;; Record the workout
    (map-set workouts
      { user: user, workout-id: new-count }
      {
        exercise: exercise,
        reps: reps,
        weight: weight,
        sets: sets,
        timestamp: timestamp,
        notes: notes,
        verified: true
      }
    )
    
    ;; Update user workout count
    (map-set user-workout-count
      { user: user }
      { count: new-count }
    )
    
    ;; Update stats and records
    (update-user-stats user reps weight sets timestamp)
    (update-personal-record user exercise weight reps timestamp)
    (update-leaderboard user exercise weight reps)
    
    ;; Update global counters
    (var-set total-reps (+ (var-get total-reps) (* reps sets)))
    (var-set total-workouts (+ (var-get total-workouts) u1))
    (var-set next-workout-id (+ (var-get next-workout-id) u1))
    
    (ok new-count)
  )
)

(define-public (verify-workout (user principal) (workout-id uint))
  (let
    (
      (workout (unwrap! (get-workout user workout-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set workouts
      { user: user, workout-id: workout-id }
      (merge workout { verified: true })
    )
    
    (ok true)
  )
)

(define-public (toggle-contract-status)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-active (not (var-get contract-active)))
    (ok (var-get contract-active))
  )
)

(define-public (update-workout-notes (workout-id uint) (new-notes (string-utf8 200)))
  (let
    (
      (user tx-sender)
      (workout (unwrap! (get-workout user workout-id) err-not-found))
    )
    (map-set workouts
      { user: user, workout-id: workout-id }
      (merge workout { notes: new-notes })
    )
    
    (ok true)
  )
)

;; title: sweat-equity-ledger
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

