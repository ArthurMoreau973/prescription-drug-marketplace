;; Prescription Router Contract
;; Manages electronic prescription routing, price comparison, and pharmacy selection

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-pharmacy-not-registered (err u105))
(define-constant err-prescription-not-pending (err u106))

;; Data Variables
(define-data-var prescription-nonce uint u0)
(define-data-var pharmacy-nonce uint u0)

;; Data Maps
(define-map prescriptions
  { prescription-id: uint }
  {
    patient: principal,
    provider: principal,
    medication-name: (string-ascii 100),
    dosage: (string-ascii 50),
    quantity: uint,
    refills: uint,
    is-generic: bool,
    chosen-pharmacy: (optional principal),
    status: (string-ascii 20),
    created-at: uint,
    filled-at: (optional uint)
  }
)

(define-map pharmacies
  { pharmacy-id: principal }
  {
    name: (string-ascii 100),
    location: (string-ascii 200),
    is-active: bool,
    total-prescriptions-filled: uint,
    registered-at: uint
  }
)

(define-map pharmacy-prices
  { pharmacy-id: principal, medication-name: (string-ascii 100) }
  {
    cash-price: uint,
    insurance-copay: uint,
    discount-program-price: uint,
    last-updated: uint
  }
)

(define-map prescription-history
  { patient: principal, prescription-id: uint }
  { filled: bool }
)

(define-map patient-reminders
  { patient: principal, prescription-id: uint }
  {
    next-reminder: uint,
    reminder-count: uint,
    adherence-score: uint
  }
)

(define-map prior-authorizations
  { prescription-id: uint }
  {
    status: (string-ascii 20),
    insurer: (optional principal),
    submitted-at: uint,
    approved-at: (optional uint)
  }
)

;; Private Functions
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

;; Public Functions - Pharmacy Management
(define-public (register-pharmacy (name (string-ascii 100)) (location (string-ascii 200)))
  (let
    (
      (pharmacy-id tx-sender)
    )
    (asserts! (is-none (map-get? pharmacies { pharmacy-id: pharmacy-id })) err-already-exists)
    (ok (map-set pharmacies
      { pharmacy-id: pharmacy-id }
      {
        name: name,
        location: location,
        is-active: true,
        total-prescriptions-filled: u0,
        registered-at: stacks-block-height
      }
    ))
  )
)

(define-public (update-pharmacy-status (pharmacy-id principal) (is-active bool))
  (let
    (
      (pharmacy (unwrap! (map-get? pharmacies { pharmacy-id: pharmacy-id }) err-not-found))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (ok (map-set pharmacies
      { pharmacy-id: pharmacy-id }
      (merge pharmacy { is-active: is-active })
    ))
  )
)

(define-public (set-medication-price 
  (medication-name (string-ascii 100))
  (cash-price uint)
  (insurance-copay uint)
  (discount-program-price uint))
  (let
    (
      (pharmacy-id tx-sender)
      (pharmacy (unwrap! (map-get? pharmacies { pharmacy-id: pharmacy-id }) err-pharmacy-not-registered))
    )
    (asserts! (get is-active pharmacy) err-unauthorized)
    (ok (map-set pharmacy-prices
      { pharmacy-id: pharmacy-id, medication-name: medication-name }
      {
        cash-price: cash-price,
        insurance-copay: insurance-copay,
        discount-program-price: discount-program-price,
        last-updated: stacks-block-height
      }
    ))
  )
)

;; Public Functions - Prescription Management
(define-public (submit-prescription
  (patient principal)
  (medication-name (string-ascii 100))
  (dosage (string-ascii 50))
  (quantity uint)
  (refills uint)
  (is-generic bool))
  (let
    (
      (prescription-id (var-get prescription-nonce))
    )
    (map-set prescriptions
      { prescription-id: prescription-id }
      {
        patient: patient,
        provider: tx-sender,
        medication-name: medication-name,
        dosage: dosage,
        quantity: quantity,
        refills: refills,
        is-generic: is-generic,
        chosen-pharmacy: none,
        status: "pending",
        created-at: stacks-block-height,
        filled-at: none
      }
    )
    (var-set prescription-nonce (+ prescription-id u1))
    (ok prescription-id)
  )
)

(define-public (select-pharmacy (prescription-id uint) (pharmacy-id principal))
  (let
    (
      (prescription (unwrap! (map-get? prescriptions { prescription-id: prescription-id }) err-not-found))
      (pharmacy (unwrap! (map-get? pharmacies { pharmacy-id: pharmacy-id }) err-pharmacy-not-registered))
    )
    (asserts! (is-eq tx-sender (get patient prescription)) err-unauthorized)
    (asserts! (is-eq (get status prescription) "pending") err-prescription-not-pending)
    (asserts! (get is-active pharmacy) err-unauthorized)
    (ok (map-set prescriptions
      { prescription-id: prescription-id }
      (merge prescription { 
        chosen-pharmacy: (some pharmacy-id),
        status: "routed"
      })
    ))
  )
)

(define-public (fill-prescription (prescription-id uint))
  (let
    (
      (prescription (unwrap! (map-get? prescriptions { prescription-id: prescription-id }) err-not-found))
      (pharmacy-id tx-sender)
      (pharmacy (unwrap! (map-get? pharmacies { pharmacy-id: pharmacy-id }) err-pharmacy-not-registered))
    )
    (asserts! (is-eq (some pharmacy-id) (get chosen-pharmacy prescription)) err-unauthorized)
    (asserts! (is-eq (get status prescription) "routed") err-invalid-status)
    (map-set prescriptions
      { prescription-id: prescription-id }
      (merge prescription { 
        status: "filled",
        filled-at: (some stacks-block-height)
      })
    )
    (map-set prescription-history
      { patient: (get patient prescription), prescription-id: prescription-id }
      { filled: true }
    )
    (ok (map-set pharmacies
      { pharmacy-id: pharmacy-id }
      (merge pharmacy { 
        total-prescriptions-filled: (+ (get total-prescriptions-filled pharmacy) u1)
      })
    ))
  )
)

(define-public (submit-prior-authorization (prescription-id uint) (insurer principal))
  (let
    (
      (prescription (unwrap! (map-get? prescriptions { prescription-id: prescription-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get provider prescription)) err-unauthorized)
    (ok (map-set prior-authorizations
      { prescription-id: prescription-id }
      {
        status: "pending",
        insurer: (some insurer),
        submitted-at: stacks-block-height,
        approved-at: none
      }
    ))
  )
)

(define-public (approve-prior-authorization (prescription-id uint))
  (let
    (
      (prior-auth (unwrap! (map-get? prior-authorizations { prescription-id: prescription-id }) err-not-found))
    )
    (asserts! (is-eq (some tx-sender) (get insurer prior-auth)) err-unauthorized)
    (ok (map-set prior-authorizations
      { prescription-id: prescription-id }
      (merge prior-auth { 
        status: "approved",
        approved-at: (some stacks-block-height)
      })
    ))
  )
)

(define-public (set-medication-reminder (prescription-id uint) (next-reminder-block uint))
  (let
    (
      (prescription (unwrap! (map-get? prescriptions { prescription-id: prescription-id }) err-not-found))
      (patient (get patient prescription))
    )
    (asserts! (is-eq tx-sender patient) err-unauthorized)
    (ok (map-set patient-reminders
      { patient: patient, prescription-id: prescription-id }
      {
        next-reminder: next-reminder-block,
        reminder-count: u0,
        adherence-score: u100
      }
    ))
  )
)

;; Read-only Functions
(define-read-only (get-prescription (prescription-id uint))
  (map-get? prescriptions { prescription-id: prescription-id })
)

(define-read-only (get-pharmacy (pharmacy-id principal))
  (map-get? pharmacies { pharmacy-id: pharmacy-id })
)

(define-read-only (get-medication-price (pharmacy-id principal) (medication-name (string-ascii 100)))
  (map-get? pharmacy-prices { pharmacy-id: pharmacy-id, medication-name: medication-name })
)

(define-read-only (get-prior-authorization (prescription-id uint))
  (map-get? prior-authorizations { prescription-id: prescription-id })
)

(define-read-only (get-patient-reminder (patient principal) (prescription-id uint))
  (map-get? patient-reminders { patient: patient, prescription-id: prescription-id })
)

(define-read-only (get-prescription-history (patient principal) (prescription-id uint))
  (map-get? prescription-history { patient: patient, prescription-id: prescription-id })
)

(define-read-only (get-prescription-count)
  (var-get prescription-nonce)
)

;; title: prescription-router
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

