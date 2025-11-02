;; Aspirational Check-In Simulator
;; A smart contract for tracking and backfilling gym check-ins
;; Helps users maintain workout accountability and boost motivation

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-checked-in (err u102))
(define-constant err-invalid-date (err u103))
(define-constant err-future-date (err u104))
(define-constant err-unauthorized (err u105))

;; Data Variables
(define-data-var total-checkins uint u0)
(define-data-var contract-active bool true)

;; Data Maps
;; Track individual check-ins with detailed information
(define-map check-ins
  { user: principal, check-in-id: uint }
  {
    timestamp: uint,
    check-in-type: (string-ascii 20),
    location: (string-ascii 50),
    notes: (string-utf8 200),
    verified: bool
  }
)

;; Track user statistics
(define-map user-stats
  { user: principal }
  {
    total-visits: uint,
    last-visit: uint,
    streak-count: uint,
    imaginary-visits: uint,
    real-visits: uint
  }
)

;; Track check-in count per user
(define-map user-checkin-count
  { user: principal }
  { count: uint }
)

;; Track daily check-ins to prevent duplicates
(define-map daily-checkins
  { user: principal, day: uint }
  { checked-in: bool }
)

;; Read-only functions
(define-read-only (get-check-in (user principal) (check-in-id uint))
  (map-get? check-ins { user: user, check-in-id: check-in-id })
)

(define-read-only (get-user-stats (user principal))
  (map-get? user-stats { user: user })
)

(define-read-only (get-user-checkin-count (user principal))
  (default-to 
    { count: u0 }
    (map-get? user-checkin-count { user: user })
  )
)

(define-read-only (get-total-checkins)
  (var-get total-checkins)
)

(define-read-only (is-checked-in-today (user principal) (day uint))
  (default-to
    false
    (get checked-in (map-get? daily-checkins { user: user, day: day }))
  )
)

(define-read-only (get-contract-status)
  (var-get contract-active)
)

(define-read-only (calculate-day (timestamp uint))
  (/ timestamp u86400)
)

;; Private functions
(define-private (update-user-stats (user principal) (timestamp uint) (is-real bool))
  (let
    (
      (current-stats (default-to
        { total-visits: u0, last-visit: u0, streak-count: u0, imaginary-visits: u0, real-visits: u0 }
        (map-get? user-stats { user: user })
      ))
      (new-total (+ (get total-visits current-stats) u1))
      (new-imaginary (if is-real (get imaginary-visits current-stats) (+ (get imaginary-visits current-stats) u1)))
      (new-real (if is-real (+ (get real-visits current-stats) u1) (get real-visits current-stats)))
    )
    (map-set user-stats
      { user: user }
      {
        total-visits: new-total,
        last-visit: timestamp,
        streak-count: (calculate-streak (get last-visit current-stats) timestamp),
        imaginary-visits: new-imaginary,
        real-visits: new-real
      }
    )
  )
)

(define-private (calculate-streak (last-timestamp uint) (current-timestamp uint))
  (let
    (
      (last-day (calculate-day last-timestamp))
      (current-day (calculate-day current-timestamp))
      (day-diff (if (> current-day last-day) (- current-day last-day) u0))
    )
    (if (<= day-diff u1)
      u1
      u0
    )
  )
)

;; Public functions
(define-public (check-in (location (string-ascii 50)) (notes (string-utf8 200)))
  (let
    (
      (user tx-sender)
      (timestamp stacks-block-height)
      (day (calculate-day timestamp))
      (user-count (get count (get-user-checkin-count user)))
      (new-count (+ user-count u1))
    )
    (asserts! (var-get contract-active) err-unauthorized)
    (asserts! (not (is-checked-in-today user day)) err-already-checked-in)
    
    ;; Record the check-in
    (map-set check-ins
      { user: user, check-in-id: new-count }
      {
        timestamp: timestamp,
        check-in-type: "real",
        location: location,
        notes: notes,
        verified: true
      }
    )
    
    ;; Update user check-in count
    (map-set user-checkin-count
      { user: user }
      { count: new-count }
    )
    
    ;; Mark daily check-in
    (map-set daily-checkins
      { user: user, day: day }
      { checked-in: true }
    )
    
    ;; Update stats
    (update-user-stats user timestamp true)
    (var-set total-checkins (+ (var-get total-checkins) u1))
    
    (ok new-count)
  )
)

(define-public (backfill-checkin (timestamp uint) (location (string-ascii 50)) (notes (string-utf8 200)))
  (let
    (
      (user tx-sender)
      (day (calculate-day timestamp))
      (user-count (get count (get-user-checkin-count user)))
      (new-count (+ user-count u1))
    )
    (asserts! (var-get contract-active) err-unauthorized)
    (asserts! (< timestamp stacks-block-height) err-future-date)
    (asserts! (not (is-checked-in-today user day)) err-already-checked-in)
    
    ;; Record the backfilled check-in
    (map-set check-ins
      { user: user, check-in-id: new-count }
      {
        timestamp: timestamp,
        check-in-type: "imaginary",
        location: location,
        notes: notes,
        verified: false
      }
    )
    
    ;; Update user check-in count
    (map-set user-checkin-count
      { user: user }
      { count: new-count }
    )
    
    ;; Mark daily check-in
    (map-set daily-checkins
      { user: user, day: day }
      { checked-in: true }
    )
    
    ;; Update stats
    (update-user-stats user timestamp false)
    (var-set total-checkins (+ (var-get total-checkins) u1))
    
    (ok new-count)
  )
)

(define-public (toggle-contract-status)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-active (not (var-get contract-active)))
    (ok (var-get contract-active))
  )
)

(define-public (verify-checkin (user principal) (check-in-id uint))
  (let
    (
      (checkin (unwrap! (get-check-in user check-in-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set check-ins
      { user: user, check-in-id: check-in-id }
      (merge checkin { verified: true })
    )
    
    (ok true)
  )
)

;; title: aspirational-checkin-simulator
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

