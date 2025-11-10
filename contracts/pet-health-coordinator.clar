;; Pet Health Coordinator Smart Contract
;; Comprehensive decentralized pet care coordination platform

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-not-provider (err u105))
(define-constant err-not-available (err u106))
(define-constant err-invalid-rating (err u107))

;; Provider types
(define-constant provider-veterinarian u1)
(define-constant provider-pet-sitter u2)
(define-constant provider-groomer u3)
(define-constant provider-trainer u4)

;; Appointment status
(define-constant status-pending u1)
(define-constant status-confirmed u2)
(define-constant status-completed u3)
(define-constant status-cancelled u4)

;; Emergency priority levels
(define-constant priority-low u1)
(define-constant priority-medium u2)
(define-constant priority-high u3)
(define-constant priority-critical u4)

;; Data Variables
(define-data-var pet-count uint u0)
(define-data-var provider-count uint u0)
(define-data-var appointment-count uint u0)
(define-data-var health-record-count uint u0)
(define-data-var review-count uint u0)
(define-data-var emergency-count uint u0)

;; Data Maps

;; Pets registry
(define-map pets
  { pet-id: uint }
  {
    owner: principal,
    name: (string-ascii 50),
    species: (string-ascii 30),
    breed: (string-ascii 50),
    age: uint,
    microchip: (string-ascii 50),
    special-needs: (string-ascii 200),
    registered-at: uint,
    is-active: bool
  }
)

;; Pet ownership lookup
(define-map pet-ownership
  { owner: principal, index: uint }
  { pet-id: uint }
)

(define-map owner-pet-count
  { owner: principal }
  { count: uint }
)

;; Care providers registry
(define-map providers
  { provider-id: uint }
  {
    wallet: principal,
    provider-type: uint,
    credentials: (string-ascii 200),
    specialization: (string-ascii 200),
    service-area: (string-ascii 100),
    is-emergency-available: bool,
    total-appointments: uint,
    completed-appointments: uint,
    average-rating: uint,
    total-reviews: uint,
    is-verified: bool,
    is-active: bool,
    registered-at: uint
  }
)

;; Provider lookup by wallet
(define-map provider-lookup
  { wallet: principal }
  { provider-id: uint }
)

;; Health records
(define-map health-records
  { record-id: uint }
  {
    pet-id: uint,
    provider-id: uint,
    record-type: (string-ascii 50),
    diagnosis: (string-ascii 300),
    treatment: (string-ascii 300),
    medications: (string-ascii 200),
    follow-up-date: uint,
    notes: (string-ascii 500),
    recorded-at: uint,
    recorded-by: principal
  }
)

;; Pet health records index
(define-map pet-health-index
  { pet-id: uint, index: uint }
  { record-id: uint }
)

(define-map pet-record-count
  { pet-id: uint }
  { count: uint }
)

;; Appointments
(define-map appointments
  { appointment-id: uint }
  {
    pet-id: uint,
    owner: principal,
    provider-id: uint,
    service-type: (string-ascii 100),
    appointment-date: uint,
    duration-minutes: uint,
    status: uint,
    cost: uint,
    notes: (string-ascii 300),
    created-at: uint,
    updated-at: uint
  }
)

;; Reviews and ratings
(define-map reviews
  { review-id: uint }
  {
    appointment-id: uint,
    provider-id: uint,
    reviewer: principal,
    rating: uint,
    comment: (string-ascii 500),
    created-at: uint
  }
)

;; Emergency situations
(define-map emergencies
  { emergency-id: uint }
  {
    pet-id: uint,
    owner: principal,
    priority: uint,
    situation: (string-ascii 300),
    location: (string-ascii 200),
    assigned-provider: (optional uint),
    status: uint,
    created-at: uint,
    resolved-at: (optional uint)
  }
)

;; Private Functions

(define-private (calculate-new-rating (current-avg uint) (total-reviews uint) (new-rating uint))
  (/ (+ (* current-avg total-reviews) new-rating) (+ total-reviews u1))
)

;; Public Functions

;; Register a new pet
(define-public (register-pet 
    (name (string-ascii 50))
    (species (string-ascii 30))
    (breed (string-ascii 50))
    (age uint)
    (microchip (string-ascii 50))
    (special-needs (string-ascii 200)))
  (let
    (
      (new-pet-id (+ (var-get pet-count) u1))
      (owner-count (default-to { count: u0 } (map-get? owner-pet-count { owner: tx-sender })))
    )
    (asserts! (> (len name) u0) err-invalid-input)
    (map-set pets
      { pet-id: new-pet-id }
      {
        owner: tx-sender,
        name: name,
        species: species,
        breed: breed,
        age: age,
        microchip: microchip,
        special-needs: special-needs,
        registered-at: burn-block-height,
        is-active: true
      }
    )
    (map-set pet-ownership
      { owner: tx-sender, index: (get count owner-count) }
      { pet-id: new-pet-id }
    )
    (map-set owner-pet-count
      { owner: tx-sender }
      { count: (+ (get count owner-count) u1) }
    )
    (var-set pet-count new-pet-id)
    (ok new-pet-id)
  )
)

;; Register as a care provider
(define-public (register-provider
    (provider-type uint)
    (credentials (string-ascii 200))
    (specialization (string-ascii 200))
    (service-area (string-ascii 100))
    (is-emergency-available bool))
  (let
    (
      (new-provider-id (+ (var-get provider-count) u1))
    )
    (asserts! (is-none (map-get? provider-lookup { wallet: tx-sender })) err-already-exists)
    (asserts! (<= provider-type provider-trainer) err-invalid-input)
    (map-set providers
      { provider-id: new-provider-id }
      {
        wallet: tx-sender,
        provider-type: provider-type,
        credentials: credentials,
        specialization: specialization,
        service-area: service-area,
        is-emergency-available: is-emergency-available,
        total-appointments: u0,
        completed-appointments: u0,
        average-rating: u0,
        total-reviews: u0,
        is-verified: false,
        is-active: true,
        registered-at: burn-block-height
      }
    )
    (map-set provider-lookup
      { wallet: tx-sender }
      { provider-id: new-provider-id }
    )
    (var-set provider-count new-provider-id)
    (ok new-provider-id)
  )
)

;; Create health record
(define-public (create-health-record
    (pet-id uint)
    (record-type (string-ascii 50))
    (diagnosis (string-ascii 300))
    (treatment (string-ascii 300))
    (medications (string-ascii 200))
    (follow-up-date uint)
    (notes (string-ascii 500)))
  (let
    (
      (pet-info (unwrap! (map-get? pets { pet-id: pet-id }) err-not-found))
      (provider-info (map-get? provider-lookup { wallet: tx-sender }))
      (new-record-id (+ (var-get health-record-count) u1))
      (pet-records (default-to { count: u0 } (map-get? pet-record-count { pet-id: pet-id })))
    )
    (asserts! (or 
      (is-eq (get owner pet-info) tx-sender)
      (is-some provider-info)
    ) err-unauthorized)
    (map-set health-records
      { record-id: new-record-id }
      {
        pet-id: pet-id,
        provider-id: (match provider-info
          provider-data (get provider-id provider-data)
          u0
        ),
        record-type: record-type,
        diagnosis: diagnosis,
        treatment: treatment,
        medications: medications,
        follow-up-date: follow-up-date,
        notes: notes,
        recorded-at: burn-block-height,
        recorded-by: tx-sender
      }
    )
    (map-set pet-health-index
      { pet-id: pet-id, index: (get count pet-records) }
      { record-id: new-record-id }
    )
    (map-set pet-record-count
      { pet-id: pet-id }
      { count: (+ (get count pet-records) u1) }
    )
    (var-set health-record-count new-record-id)
    (ok new-record-id)
  )
)

;; Book appointment
(define-public (book-appointment
    (pet-id uint)
    (provider-id uint)
    (service-type (string-ascii 100))
    (appointment-date uint)
    (duration-minutes uint)
    (cost uint)
    (notes (string-ascii 300)))
  (let
    (
      (pet-info (unwrap! (map-get? pets { pet-id: pet-id }) err-not-found))
      (provider-info (unwrap! (map-get? providers { provider-id: provider-id }) err-not-found))
      (new-appointment-id (+ (var-get appointment-count) u1))
    )
    (asserts! (is-eq (get owner pet-info) tx-sender) err-unauthorized)
    (asserts! (get is-active provider-info) err-not-available)
    (map-set appointments
      { appointment-id: new-appointment-id }
      {
        pet-id: pet-id,
        owner: tx-sender,
        provider-id: provider-id,
        service-type: service-type,
        appointment-date: appointment-date,
        duration-minutes: duration-minutes,
        status: status-pending,
        cost: cost,
        notes: notes,
        created-at: burn-block-height,
        updated-at: burn-block-height
      }
    )
    (map-set providers
      { provider-id: provider-id }
      (merge provider-info { total-appointments: (+ (get total-appointments provider-info) u1) })
    )
    (var-set appointment-count new-appointment-id)
    (ok new-appointment-id)
  )
)

;; Complete appointment
(define-public (complete-appointment (appointment-id uint))
  (let
    (
      (appointment (unwrap! (map-get? appointments { appointment-id: appointment-id }) err-not-found))
      (provider-info (unwrap! (map-get? providers { provider-id: (get provider-id appointment) }) err-not-found))
    )
    (asserts! (is-eq (get wallet provider-info) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status appointment) status-confirmed) err-invalid-input)
    (map-set appointments
      { appointment-id: appointment-id }
      (merge appointment { 
        status: status-completed,
        updated-at: burn-block-height
      })
    )
    (map-set providers
      { provider-id: (get provider-id appointment) }
      (merge provider-info { 
        completed-appointments: (+ (get completed-appointments provider-info) u1)
      })
    )
    (ok true)
  )
)

;; Submit review
(define-public (submit-review
    (appointment-id uint)
    (provider-id uint)
    (rating uint)
    (comment (string-ascii 500)))
  (let
    (
      (appointment (unwrap! (map-get? appointments { appointment-id: appointment-id }) err-not-found))
      (provider-info (unwrap! (map-get? providers { provider-id: provider-id }) err-not-found))
      (new-review-id (+ (var-get review-count) u1))
      (new-avg (calculate-new-rating 
        (get average-rating provider-info)
        (get total-reviews provider-info)
        rating
      ))
    )
    (asserts! (is-eq (get owner appointment) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status appointment) status-completed) err-invalid-input)
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating)
    (map-set reviews
      { review-id: new-review-id }
      {
        appointment-id: appointment-id,
        provider-id: provider-id,
        reviewer: tx-sender,
        rating: rating,
        comment: comment,
        created-at: burn-block-height
      }
    )
    (map-set providers
      { provider-id: provider-id }
      (merge provider-info {
        average-rating: new-avg,
        total-reviews: (+ (get total-reviews provider-info) u1)
      })
    )
    (var-set review-count new-review-id)
    (ok new-review-id)
  )
)

;; Report emergency
(define-public (report-emergency
    (pet-id uint)
    (priority uint)
    (situation (string-ascii 300))
    (location (string-ascii 200)))
  (let
    (
      (pet-info (unwrap! (map-get? pets { pet-id: pet-id }) err-not-found))
      (new-emergency-id (+ (var-get emergency-count) u1))
    )
    (asserts! (is-eq (get owner pet-info) tx-sender) err-unauthorized)
    (asserts! (<= priority priority-critical) err-invalid-input)
    (map-set emergencies
      { emergency-id: new-emergency-id }
      {
        pet-id: pet-id,
        owner: tx-sender,
        priority: priority,
        situation: situation,
        location: location,
        assigned-provider: none,
        status: status-pending,
        created-at: burn-block-height,
        resolved-at: none
      }
    )
    (var-set emergency-count new-emergency-id)
    (ok new-emergency-id)
  )
)

;; Update provider availability
(define-public (update-provider-availability (is-emergency-available bool))
  (let
    (
      (provider-lookup-data (unwrap! (map-get? provider-lookup { wallet: tx-sender }) err-not-provider))
      (provider-info (unwrap! (map-get? providers { provider-id: (get provider-id provider-lookup-data) }) err-not-found))
    )
    (map-set providers
      { provider-id: (get provider-id provider-lookup-data) }
      (merge provider-info { is-emergency-available: is-emergency-available })
    )
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-pet-info (pet-id uint))
  (map-get? pets { pet-id: pet-id })
)

(define-read-only (get-provider-info (provider-id uint))
  (map-get? providers { provider-id: provider-id })
)

(define-read-only (get-health-record (record-id uint))
  (map-get? health-records { record-id: record-id })
)

(define-read-only (get-appointment (appointment-id uint))
  (map-get? appointments { appointment-id: appointment-id })
)

(define-read-only (get-review (review-id uint))
  (map-get? reviews { review-id: review-id })
)

(define-read-only (get-emergency (emergency-id uint))
  (map-get? emergencies { emergency-id: emergency-id })
)

(define-read-only (get-pet-count)
  (var-get pet-count)
)

(define-read-only (get-provider-count)
  (var-get provider-count)
)

(define-read-only (get-provider-id-by-wallet (wallet principal))
  (map-get? provider-lookup { wallet: wallet })
)

(define-read-only (get-owner-pets (owner principal))
  (map-get? owner-pet-count { owner: owner })
)

