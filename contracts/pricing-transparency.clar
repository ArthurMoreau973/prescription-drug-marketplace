;; Pricing Transparency Contract
;; Displays drug prices, exposes PBM spreads, enables direct contracting, and provides cost savings reports

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-manufacturer-not-registered (err u105))

;; Data Variables
(define-data-var drug-nonce uint u0)
(define-data-var interaction-nonce uint u0)

;; Data Maps
(define-map drug-prices
  { drug-name: (string-ascii 100), pharmacy-id: principal }
  {
    cash-price: uint,
    insurance-copay: uint,
    discount-program: uint,
    pbm-spread: uint,
    pbm-rebate: uint,
    last-updated: uint,
    pharmacy-name: (string-ascii 100)
  }
)

(define-map manufacturers
  { manufacturer-id: principal }
  {
    name: (string-ascii 100),
    is-active: bool,
    total-contracts: uint,
    registered-at: uint
  }
)

(define-map direct-contracts
  { manufacturer-id: principal, pharmacy-id: principal, drug-name: (string-ascii 100) }
  {
    contract-price: uint,
    volume-discount: uint,
    effective-date: uint,
    expiry-date: uint,
    is-active: bool
  }
)

(define-map international-reference-prices
  { drug-name: (string-ascii 100), country-code: (string-ascii 3) }
  {
    price: uint,
    currency: (string-ascii 3),
    last-updated: uint
  }
)

(define-map drug-interactions
  { interaction-id: uint }
  {
    drug-a: (string-ascii 100),
    drug-b: (string-ascii 100),
    severity: (string-ascii 20),
    description: (string-ascii 500),
    created-at: uint
  }
)

(define-map patient-assistance-programs
  { program-id: uint }
  {
    manufacturer-id: principal,
    drug-name: (string-ascii 100),
    income-limit: uint,
    discount-percentage: uint,
    max-savings: uint,
    is-active: bool
  }
)

(define-map patient-savings
  { patient: principal, drug-name: (string-ascii 100) }
  {
    total-saved: uint,
    traditional-cost: uint,
    actual-cost: uint,
    savings-count: uint
  }
)

(define-map pbm-arrangements
  { pbm-id: principal, drug-name: (string-ascii 100) }
  {
    spread-amount: uint,
    rebate-amount: uint,
    admin-fee: uint,
    total-markup: uint,
    last-updated: uint
  }
)

;; Private Functions
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (calculate-percentage (amount uint) (percentage uint))
  (/ (* amount percentage) u100)
)

;; Public Functions - Price Management
(define-public (register-drug-price
  (drug-name (string-ascii 100))
  (pharmacy-name (string-ascii 100))
  (cash-price uint)
  (insurance-copay uint)
  (discount-program uint)
  (pbm-spread uint)
  (pbm-rebate uint))
  (begin
    (asserts! (> cash-price u0) err-invalid-amount)
    (ok (map-set drug-prices
      { drug-name: drug-name, pharmacy-id: tx-sender }
      {
        cash-price: cash-price,
        insurance-copay: insurance-copay,
        discount-program: discount-program,
        pbm-spread: pbm-spread,
        pbm-rebate: pbm-rebate,
        last-updated: stacks-block-height,
        pharmacy-name: pharmacy-name
      }
    ))
  )
)

(define-public (update-drug-price
  (drug-name (string-ascii 100))
  (cash-price uint)
  (insurance-copay uint)
  (discount-program uint))
  (let
    (
      (existing-price (unwrap! (map-get? drug-prices { drug-name: drug-name, pharmacy-id: tx-sender }) err-not-found))
    )
    (asserts! (> cash-price u0) err-invalid-amount)
    (ok (map-set drug-prices
      { drug-name: drug-name, pharmacy-id: tx-sender }
      (merge existing-price {
        cash-price: cash-price,
        insurance-copay: insurance-copay,
        discount-program: discount-program,
        last-updated: stacks-block-height
      })
    ))
  )
)

;; Public Functions - Manufacturer Management
(define-public (register-manufacturer (name (string-ascii 100)))
  (let
    (
      (manufacturer-id tx-sender)
    )
    (asserts! (is-none (map-get? manufacturers { manufacturer-id: manufacturer-id })) err-already-exists)
    (ok (map-set manufacturers
      { manufacturer-id: manufacturer-id }
      {
        name: name,
        is-active: true,
        total-contracts: u0,
        registered-at: stacks-block-height
      }
    ))
  )
)

(define-public (create-direct-contract
  (pharmacy-id principal)
  (drug-name (string-ascii 100))
  (contract-price uint)
  (volume-discount uint)
  (duration-blocks uint))
  (let
    (
      (manufacturer-id tx-sender)
      (manufacturer (unwrap! (map-get? manufacturers { manufacturer-id: manufacturer-id }) err-manufacturer-not-registered))
    )
    (asserts! (get is-active manufacturer) err-unauthorized)
    (asserts! (> contract-price u0) err-invalid-amount)
    (map-set direct-contracts
      { manufacturer-id: manufacturer-id, pharmacy-id: pharmacy-id, drug-name: drug-name }
      {
        contract-price: contract-price,
        volume-discount: volume-discount,
        effective-date: stacks-block-height,
        expiry-date: (+ stacks-block-height duration-blocks),
        is-active: true
      }
    )
    (ok (map-set manufacturers
      { manufacturer-id: manufacturer-id }
      (merge manufacturer {
        total-contracts: (+ (get total-contracts manufacturer) u1)
      })
    ))
  )
)

(define-public (set-international-reference-price
  (drug-name (string-ascii 100))
  (country-code (string-ascii 3))
  (price uint)
  (currency (string-ascii 3)))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (> price u0) err-invalid-amount)
    (ok (map-set international-reference-prices
      { drug-name: drug-name, country-code: country-code }
      {
        price: price,
        currency: currency,
        last-updated: stacks-block-height
      }
    ))
  )
)

;; Public Functions - Drug Interactions
(define-public (register-drug-interaction
  (drug-a (string-ascii 100))
  (drug-b (string-ascii 100))
  (severity (string-ascii 20))
  (description (string-ascii 500)))
  (let
    (
      (interaction-id (var-get interaction-nonce))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (map-set drug-interactions
      { interaction-id: interaction-id }
      {
        drug-a: drug-a,
        drug-b: drug-b,
        severity: severity,
        description: description,
        created-at: stacks-block-height
      }
    )
    (var-set interaction-nonce (+ interaction-id u1))
    (ok interaction-id)
  )
)

;; Public Functions - Patient Assistance
(define-public (create-assistance-program
  (drug-name (string-ascii 100))
  (income-limit uint)
  (discount-percentage uint)
  (max-savings uint))
  (let
    (
      (manufacturer-id tx-sender)
      (manufacturer (unwrap! (map-get? manufacturers { manufacturer-id: manufacturer-id }) err-manufacturer-not-registered))
      (program-id (var-get drug-nonce))
    )
    (asserts! (get is-active manufacturer) err-unauthorized)
    (asserts! (<= discount-percentage u100) err-invalid-amount)
    (map-set patient-assistance-programs
      { program-id: program-id }
      {
        manufacturer-id: manufacturer-id,
        drug-name: drug-name,
        income-limit: income-limit,
        discount-percentage: discount-percentage,
        max-savings: max-savings,
        is-active: true
      }
    )
    (var-set drug-nonce (+ program-id u1))
    (ok program-id)
  )
)

(define-public (record-patient-savings
  (drug-name (string-ascii 100))
  (traditional-cost uint)
  (actual-cost uint))
  (let
    (
      (patient tx-sender)
      (savings (- traditional-cost actual-cost))
      (existing-savings (default-to 
        { total-saved: u0, traditional-cost: u0, actual-cost: u0, savings-count: u0 }
        (map-get? patient-savings { patient: patient, drug-name: drug-name })
      ))
    )
    (asserts! (>= traditional-cost actual-cost) err-invalid-amount)
    (ok (map-set patient-savings
      { patient: patient, drug-name: drug-name }
      {
        total-saved: (+ (get total-saved existing-savings) savings),
        traditional-cost: (+ (get traditional-cost existing-savings) traditional-cost),
        actual-cost: (+ (get actual-cost existing-savings) actual-cost),
        savings-count: (+ (get savings-count existing-savings) u1)
      }
    ))
  )
)

;; Public Functions - PBM Transparency
(define-public (register-pbm-arrangement
  (drug-name (string-ascii 100))
  (spread-amount uint)
  (rebate-amount uint)
  (admin-fee uint))
  (let
    (
      (pbm-id tx-sender)
      (total-markup (+ (+ spread-amount rebate-amount) admin-fee))
    )
    (ok (map-set pbm-arrangements
      { pbm-id: pbm-id, drug-name: drug-name }
      {
        spread-amount: spread-amount,
        rebate-amount: rebate-amount,
        admin-fee: admin-fee,
        total-markup: total-markup,
        last-updated: stacks-block-height
      }
    ))
  )
)

;; Read-only Functions
(define-read-only (get-drug-price (drug-name (string-ascii 100)) (pharmacy-id principal))
  (map-get? drug-prices { drug-name: drug-name, pharmacy-id: pharmacy-id })
)

(define-read-only (get-manufacturer (manufacturer-id principal))
  (map-get? manufacturers { manufacturer-id: manufacturer-id })
)

(define-read-only (get-direct-contract (manufacturer-id principal) (pharmacy-id principal) (drug-name (string-ascii 100)))
  (map-get? direct-contracts { manufacturer-id: manufacturer-id, pharmacy-id: pharmacy-id, drug-name: drug-name })
)

(define-read-only (get-international-price (drug-name (string-ascii 100)) (country-code (string-ascii 3)))
  (map-get? international-reference-prices { drug-name: drug-name, country-code: country-code })
)

(define-read-only (get-drug-interaction (interaction-id uint))
  (map-get? drug-interactions { interaction-id: interaction-id })
)

(define-read-only (get-assistance-program (program-id uint))
  (map-get? patient-assistance-programs { program-id: program-id })
)

(define-read-only (get-patient-savings (patient principal) (drug-name (string-ascii 100)))
  (map-get? patient-savings { patient: patient, drug-name: drug-name })
)

(define-read-only (get-pbm-arrangement (pbm-id principal) (drug-name (string-ascii 100)))
  (map-get? pbm-arrangements { pbm-id: pbm-id, drug-name: drug-name })
)

(define-read-only (calculate-savings-percentage (patient principal) (drug-name (string-ascii 100)))
  (let
    (
      (savings-data (map-get? patient-savings { patient: patient, drug-name: drug-name }))
    )
    (match savings-data
      data
        (if (> (get traditional-cost data) u0)
          (ok (/ (* (get total-saved data) u100) (get traditional-cost data)))
          (ok u0)
        )
      (ok u0)
    )
  )
)

(define-read-only (get-total-interaction-count)
  (var-get interaction-nonce)
)

;; title: pricing-transparency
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

