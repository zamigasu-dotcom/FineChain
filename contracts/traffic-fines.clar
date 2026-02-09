;; FineChain - Blockchain Traffic Fines Smart Contract
;; A transparent, immutable system for managing traffic violations and fines

;; Contract Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u1001))
(define-constant ERR-INVALID-FINE (err u1002))
(define-constant ERR-ALREADY-PAID (err u1003))
(define-constant ERR-INSUFFICIENT-PAYMENT (err u1004))
(define-constant ERR-VEHICLE-NOT-REGISTERED (err u1005))
(define-constant ERR-APPEAL-NOT-ALLOWED (err u1006))
(define-constant ERR-INVALID-APPEAL (err u1007))
(define-constant ERR-FINE-NOT-FOUND (err u1008))
(define-constant ERR-INVALID-AMOUNT (err u1009))
(define-constant ERR-ALREADY-APPEALED (err u1010))

;; Data Variables
(define-data-var fine-id-nonce uint u0)
(define-data-var contract-balance uint u0)
(define-data-var total-fines-issued uint u0)
(define-data-var total-fines-paid uint u0)

;; Data Maps
;; Main fines storage with comprehensive fine information
(define-map fines
  { fine-id: uint }
  {
    license-plate: (string-ascii 20),
    violation-type: (string-ascii 50),
    amount: uint,
    location: (string-ascii 100),
    description: (string-ascii 200),
    issued-by: principal,
    issued-at: uint,
    status: (string-ascii 20),
    paid-at: (optional uint),
    appeal-reason: (optional (string-ascii 200)),
    appeal-status: (optional (string-ascii 20)),
    appeal-resolved-by: (optional principal),
    appeal-resolved-at: (optional uint)
  }
)

;; Vehicle ownership registry
(define-map vehicle-owners
  { license-plate: (string-ascii 20) }
  { owner: principal, registered-at: uint }
)

;; Authorized traffic authorities
(define-map authorities
  { authority: principal }
  { 
    authorized-by: principal, 
    authorized-at: uint, 
    badge-number: (string-ascii 20),
    department: (string-ascii 50),
    is-active: bool
  }
)

;; Violation types and standard penalties
(define-map violation-types
  { violation-type: (string-ascii 50) }
  { 
    standard-penalty: uint, 
    description: (string-ascii 200),
    severity-level: uint
  }
)

;; Vehicle violation history for repeat offender tracking
(define-map vehicle-violations
  { license-plate: (string-ascii 20) }
  { 
    total-violations: uint,
    total-unpaid: uint,
    last-violation: uint,
    violation-count-last-year: uint
  }
)

;; Payment receipts for audit trail
(define-map payment-receipts
  { fine-id: uint }
  {
    paid-by: principal,
    amount-paid: uint,
    payment-method: (string-ascii 20),
    payment-timestamp: uint,
    transaction-id: (string-ascii 64)
  }
)

;; Initialize contract with default violation types
(define-private (initialize-violation-types)
  (begin
    (map-set violation-types 
      { violation-type: "SPEEDING" } 
      { standard-penalty: u100000000, description: "Exceeding posted speed limit", severity-level: u2 })
    (map-set violation-types 
      { violation-type: "PARKING" } 
      { standard-penalty: u50000000, description: "Illegal parking violation", severity-level: u1 })
    (map-set violation-types 
      { violation-type: "RED-LIGHT" } 
      { standard-penalty: u150000000, description: "Running a red light", severity-level: u3 })
    (map-set violation-types 
      { violation-type: "RECKLESS-DRIVING" } 
      { standard-penalty: u300000000, description: "Dangerous or reckless driving behavior", severity-level: u4 })
    (map-set violation-types 
      { violation-type: "DUI" } 
      { standard-penalty: u500000000, description: "Driving under the influence", severity-level: u5 })
    true
  )
)

;; Initialize the contract (called once at deployment)
(initialize-violation-types)

;; Public Functions

;; Register a vehicle with its owner
(define-public (register-vehicle (license-plate (string-ascii 20)) (owner principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-set vehicle-owners 
      { license-plate: license-plate }
      { owner: owner, registered-at: stacks-block-height }
    ))
  )
)

;; Add a traffic authority
(define-public (add-authority (authority principal) (badge-number (string-ascii 20)) (department (string-ascii 50)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-set authorities
      { authority: authority }
      { 
        authorized-by: tx-sender, 
        authorized-at: stacks-block-height,
        badge-number: badge-number,
        department: department,
        is-active: true
      }
    ))
  )
)

;; Deactivate a traffic authority
(define-public (deactivate-authority (authority principal))
  (let (
    (authority-data (unwrap! (map-get? authorities { authority: authority }) ERR-NOT-AUTHORIZED))
  )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-set authorities
      { authority: authority }
      (merge authority-data { is-active: false })
    ))
  )
)

;; Issue a new traffic fine
(define-public (issue-fine 
  (license-plate (string-ascii 20)) 
  (violation-type (string-ascii 50)) 
  (amount uint) 
  (location (string-ascii 100)) 
  (description (string-ascii 200))
)
  (let (
    (new-fine-id (+ (var-get fine-id-nonce) u1))
    (authority-data (unwrap! (map-get? authorities { authority: tx-sender }) ERR-NOT-AUTHORIZED))
    (vehicle-data (default-to 
      { total-violations: u0, total-unpaid: u0, last-violation: u0, violation-count-last-year: u0 } 
      (map-get? vehicle-violations { license-plate: license-plate })
    ))
  )
    ;; Verify authority is active
    (asserts! (get is-active authority-data) ERR-NOT-AUTHORIZED)
    ;; Verify vehicle is registered
    (asserts! (is-some (map-get? vehicle-owners { license-plate: license-plate })) ERR-VEHICLE-NOT-REGISTERED)
    ;; Verify amount is positive
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    
    ;; Create the fine record
    (map-set fines
      { fine-id: new-fine-id }
      {
        license-plate: license-plate,
        violation-type: violation-type,
        amount: amount,
        location: location,
        description: description,
        issued-by: tx-sender,
        issued-at: stacks-block-height,
        status: "OUTSTANDING",
        paid-at: none,
        appeal-reason: none,
        appeal-status: none,
        appeal-resolved-by: none,
        appeal-resolved-at: none
      }
    )
    
    ;; Update vehicle violation history
    (map-set vehicle-violations
      { license-plate: license-plate }
      {
        total-violations: (+ (get total-violations vehicle-data) u1),
        total-unpaid: (+ (get total-unpaid vehicle-data) u1),
        last-violation: stacks-block-height,
        violation-count-last-year: (+ (get violation-count-last-year vehicle-data) u1)
      }
    )
    
    ;; Update counters
    (var-set fine-id-nonce new-fine-id)
    (var-set total-fines-issued (+ (var-get total-fines-issued) u1))
    
    (ok new-fine-id)
  )
)

;; Pay a fine
(define-public (pay-fine (fine-id uint))
  (let (
    (fine-data (unwrap! (map-get? fines { fine-id: fine-id }) ERR-FINE-NOT-FOUND))
    (vehicle-data (unwrap! (map-get? vehicle-violations { license-plate: (get license-plate fine-data) }) ERR-VEHICLE-NOT-REGISTERED))
  )
    ;; Verify fine exists and is not already paid
    (asserts! (is-eq (get status fine-data) "OUTSTANDING") ERR-ALREADY-PAID)
    
    ;; Transfer payment (in a real implementation, this would handle STX transfer)
    ;; For now, we'll simulate the payment process
    
    ;; Update fine status
    (map-set fines
      { fine-id: fine-id }
      (merge fine-data { 
        status: "PAID", 
        paid-at: (some stacks-block-height)
      })
    )
    
    ;; Create payment receipt
    (map-set payment-receipts
      { fine-id: fine-id }
      {
        paid-by: tx-sender,
        amount-paid: (get amount fine-data),
        payment-method: "STX",
        payment-timestamp: stacks-block-height,
        transaction-id: "TX-PLACEHOLDER"
      }
    )
    
    ;; Update vehicle violation statistics
    (map-set vehicle-violations
      { license-plate: (get license-plate fine-data) }
      (merge vehicle-data { 
        total-unpaid: (- (get total-unpaid vehicle-data) u1)
      })
    )
    
    ;; Update contract statistics
    (var-set total-fines-paid (+ (var-get total-fines-paid) u1))
    (var-set contract-balance (+ (var-get contract-balance) (get amount fine-data)))
    
    (ok true)
  )
)

;; Submit an appeal for a fine
(define-public (appeal-fine (fine-id uint) (reason (string-ascii 200)))
  (let (
    (fine-data (unwrap! (map-get? fines { fine-id: fine-id }) ERR-FINE-NOT-FOUND))
    (vehicle-owner (unwrap! (map-get? vehicle-owners { license-plate: (get license-plate fine-data) }) ERR-VEHICLE-NOT-REGISTERED))
  )
    ;; Verify the caller is the vehicle owner
    (asserts! (is-eq tx-sender (get owner vehicle-owner)) ERR-NOT-AUTHORIZED)
    ;; Verify fine is outstanding (not paid)
    (asserts! (is-eq (get status fine-data) "OUTSTANDING") ERR-APPEAL-NOT-ALLOWED)
    ;; Verify not already appealed
    (asserts! (is-none (get appeal-status fine-data)) ERR-ALREADY-APPEALED)
    
    ;; Update fine with appeal information
    (map-set fines
      { fine-id: fine-id }
      (merge fine-data { 
        appeal-reason: (some reason),
        appeal-status: (some "PENDING"),
        status: "UNDER-APPEAL"
      })
    )
    
    (ok true)
  )
)

;; Resolve an appeal (authorities only)
(define-public (resolve-appeal (fine-id uint) (decision (string-ascii 20)) (resolution-notes (string-ascii 200)))
  (let (
    (fine-data (unwrap! (map-get? fines { fine-id: fine-id }) ERR-FINE-NOT-FOUND))
    (authority-data (unwrap! (map-get? authorities { authority: tx-sender }) ERR-NOT-AUTHORIZED))
  )
    ;; Verify caller is an active authority
    (asserts! (get is-active authority-data) ERR-NOT-AUTHORIZED)
    ;; Verify fine has a pending appeal
    (asserts! (is-eq (unwrap! (get appeal-status fine-data) ERR-INVALID-APPEAL) "PENDING") ERR-INVALID-APPEAL)
    
    ;; Update fine with resolution
    (map-set fines
      { fine-id: fine-id }
      (merge fine-data { 
        appeal-status: (some decision),
        appeal-resolved-by: (some tx-sender),
        appeal-resolved-at: (some stacks-block-height),
        status: (if (is-eq decision "UPHELD") "DISMISSED" "OUTSTANDING")
      })
    )
    
    (ok true)
  )
)

;; Read-only Functions

;; Get complete fine details
(define-read-only (get-fine-details (fine-id uint))
  (map-get? fines { fine-id: fine-id })
)

;; Get vehicle owner information
(define-read-only (get-vehicle-owner (license-plate (string-ascii 20)))
  (map-get? vehicle-owners { license-plate: license-plate })
)

;; Get authority information
(define-read-only (get-authority-info (authority principal))
  (map-get? authorities { authority: authority })
)

;; Get violation type information
(define-read-only (get-violation-type-info (violation-type (string-ascii 50)))
  (map-get? violation-types { violation-type: violation-type })
)

;; Get vehicle violation history
(define-read-only (get-vehicle-history (license-plate (string-ascii 20)))
  (map-get? vehicle-violations { license-plate: license-plate })
)

;; Get payment receipt
(define-read-only (get-payment-receipt (fine-id uint))
  (map-get? payment-receipts { fine-id: fine-id })
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-fines-issued: (var-get total-fines-issued),
    total-fines-paid: (var-get total-fines-paid),
    contract-balance: (var-get contract-balance),
    next-fine-id: (+ (var-get fine-id-nonce) u1)
  }
)

;; Check if principal is an active authority
(define-read-only (is-authority (principal principal))
  (match (map-get? authorities { authority: principal })
    authority-data (get is-active authority-data)
    false
  )
)

;; Get outstanding fines for a vehicle
(define-read-only (get-outstanding-fines-count (license-plate (string-ascii 20)))
  (match (map-get? vehicle-violations { license-plate: license-plate })
    vehicle-data (get total-unpaid vehicle-data)
    u0
  )
)

;; title: traffic-fines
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

