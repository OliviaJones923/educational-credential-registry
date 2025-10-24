;; Verification Gateway Contract
;; Provides instant credential verification services for employers and institutions

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-authorized (err u200))
(define-constant err-verification-not-found (err u201))
(define-constant err-invalid-credential (err u202))
(define-constant err-verifier-not-registered (err u203))
(define-constant err-batch-limit-exceeded (err u204))
(define-constant err-invalid-request (err u205))

;; Data Variables
(define-data-var verification-counter uint u0)
(define-data-var verifier-counter uint u0)
(define-data-var batch-verification-limit uint u50)

;; Verification Status
(define-constant VERIFICATION-STATUS-PENDING u1)
(define-constant VERIFICATION-STATUS-VALID u2)
(define-constant VERIFICATION-STATUS-INVALID u3)
(define-constant VERIFICATION-STATUS-REVOKED u4)

;; Data Maps
(define-map verifiers
  { verifier-id: uint }
  {
    name: (string-ascii 100),
    organization: (string-ascii 100),
    verifier-address: principal,
    verification-count: uint,
    registered-at: uint,
    active: bool
  }
)

(define-map verifier-by-principal
  { verifier-address: principal }
  { verifier-id: uint }
)

(define-map verification-requests
  { verification-id: uint }
  {
    verifier-id: uint,
    credential-id: uint,
    request-timestamp: uint,
    verification-status: uint,
    credential-valid: bool,
    institution-name: (optional (string-ascii 100)),
    student-address: (optional principal),
    verification-notes: (optional (string-ascii 200))
  }
)

(define-map verifier-history
  { verifier-id: uint, index: uint }
  { verification-id: uint }
)

(define-map batch-verifications
  { batch-id: uint }
  {
    verifier-id: uint,
    total-credentials: uint,
    valid-count: uint,
    invalid-count: uint,
    revoked-count: uint,
    timestamp: uint,
    completed: bool
  }
)

(define-map batch-verification-items
  { batch-id: uint, item-index: uint }
  {
    credential-id: uint,
    verification-status: uint
  }
)

(define-map audit-logs
  { log-id: uint }
  {
    verifier-id: uint,
    action: (string-ascii 50),
    credential-id: (optional uint),
    timestamp: uint,
    result: (string-ascii 100)
  }
)

(define-map selective-disclosures
  { disclosure-id: uint }
  {
    student: principal,
    verifier-id: uint,
    credential-ids: (list 20 uint),
    disclosure-fields: (list 10 (string-ascii 30)),
    expiry-block: uint,
    active: bool
  }
)

;; Private Functions
(define-private (increment-verification-counter)
  (let ((current (var-get verification-counter)))
    (var-set verification-counter (+ current u1))
    current
  )
)

(define-private (increment-verifier-counter)
  (let ((current (var-get verifier-counter)))
    (var-set verifier-counter (+ current u1))
    current
  )
)

(define-private (is-valid-verification-status (status uint))
  (or
    (is-eq status VERIFICATION-STATUS-PENDING)
    (is-eq status VERIFICATION-STATUS-VALID)
    (is-eq status VERIFICATION-STATUS-INVALID)
    (is-eq status VERIFICATION-STATUS-REVOKED)
  )
)

;; Public Functions - Verifier Management
(define-public (register-verifier (name (string-ascii 100)) (organization (string-ascii 100)))
  (let
    (
      (verifier-id (increment-verifier-counter))
      (existing (map-get? verifier-by-principal { verifier-address: tx-sender }))
    )
    (asserts! (is-none existing) err-not-authorized)
    (map-set verifiers
      { verifier-id: verifier-id }
      {
        name: name,
        organization: organization,
        verifier-address: tx-sender,
        verification-count: u0,
        registered-at: stacks-block-height,
        active: true
      }
    )
    (map-set verifier-by-principal
      { verifier-address: tx-sender }
      { verifier-id: verifier-id }
    )
    (ok verifier-id)
  )
)

(define-public (update-verifier-status (verifier-id uint) (active bool))
  (let
    (
      (verifier (unwrap! (map-get? verifiers { verifier-id: verifier-id }) err-verifier-not-registered))
    )
    (asserts! (is-eq tx-sender contract-owner) err-not-authorized)
    (map-set verifiers
      { verifier-id: verifier-id }
      (merge verifier { active: active })
    )
    (ok true)
  )
)

;; Public Functions - Verification Services
(define-public (verify-credential (credential-id uint) (credential-valid bool) (notes (optional (string-ascii 200))))
  (let
    (
      (verifier-data (unwrap! (map-get? verifier-by-principal { verifier-address: tx-sender }) err-verifier-not-registered))
      (verifier-id (get verifier-id verifier-data))
      (verifier (unwrap! (map-get? verifiers { verifier-id: verifier-id }) err-verifier-not-registered))
      (verification-id (increment-verification-counter))
      (verification-count (get verification-count verifier))
      (status (if credential-valid VERIFICATION-STATUS-VALID VERIFICATION-STATUS-INVALID))
    )
    (asserts! (get active verifier) err-not-authorized)
    
    (map-set verification-requests
      { verification-id: verification-id }
      {
        verifier-id: verifier-id,
        credential-id: credential-id,
        request-timestamp: stacks-block-height,
        verification-status: status,
        credential-valid: credential-valid,
        institution-name: none,
        student-address: none,
        verification-notes: notes
      }
    )
    
    (map-set verifier-history
      { verifier-id: verifier-id, index: verification-count }
      { verification-id: verification-id }
    )
    
    (map-set verifiers
      { verifier-id: verifier-id }
      (merge verifier { verification-count: (+ verification-count u1) })
    )
    
    (ok verification-id)
  )
)

(define-public (batch-verify-credentials (credential-ids (list 50 uint)))
  (let
    (
      (verifier-data (unwrap! (map-get? verifier-by-principal { verifier-address: tx-sender }) err-verifier-not-registered))
      (verifier-id (get verifier-id verifier-data))
      (verifier (unwrap! (map-get? verifiers { verifier-id: verifier-id }) err-verifier-not-registered))
      (batch-id (increment-verification-counter))
      (batch-size (len credential-ids))
    )
    (asserts! (get active verifier) err-not-authorized)
    (asserts! (<= batch-size (var-get batch-verification-limit)) err-batch-limit-exceeded)
    
    (map-set batch-verifications
      { batch-id: batch-id }
      {
        verifier-id: verifier-id,
        total-credentials: batch-size,
        valid-count: u0,
        invalid-count: u0,
        revoked-count: u0,
        timestamp: stacks-block-height,
        completed: true
      }
    )
    
    (ok batch-id)
  )
)

(define-public (create-selective-disclosure
  (verifier-id uint)
  (credential-ids (list 20 uint))
  (disclosure-fields (list 10 (string-ascii 30)))
  (expiry-blocks uint)
)
  (let
    (
      (disclosure-id (increment-verification-counter))
      (expiry-block (+ stacks-block-height expiry-blocks))
    )
    (map-set selective-disclosures
      { disclosure-id: disclosure-id }
      {
        student: tx-sender,
        verifier-id: verifier-id,
        credential-ids: credential-ids,
        disclosure-fields: disclosure-fields,
        expiry-block: expiry-block,
        active: true
      }
    )
    (ok disclosure-id)
  )
)

(define-public (revoke-selective-disclosure (disclosure-id uint))
  (let
    (
      (disclosure (unwrap! (map-get? selective-disclosures { disclosure-id: disclosure-id }) err-verification-not-found))
    )
    (asserts! (is-eq tx-sender (get student disclosure)) err-not-authorized)
    (map-set selective-disclosures
      { disclosure-id: disclosure-id }
      (merge disclosure { active: false })
    )
    (ok true)
  )
)

;; Public Functions - Audit Logging
(define-public (create-audit-log
  (verifier-id uint)
  (action (string-ascii 50))
  (credential-id (optional uint))
  (result (string-ascii 100))
)
  (let
    (
      (log-id (increment-verification-counter))
    )
    (map-set audit-logs
      { log-id: log-id }
      {
        verifier-id: verifier-id,
        action: action,
        credential-id: credential-id,
        timestamp: stacks-block-height,
        result: result
      }
    )
    (ok log-id)
  )
)

;; Read-Only Functions
(define-read-only (get-verification (verification-id uint))
  (ok (map-get? verification-requests { verification-id: verification-id }))
)

(define-read-only (get-verifier (verifier-id uint))
  (ok (map-get? verifiers { verifier-id: verifier-id }))
)

(define-read-only (get-verifier-by-address (verifier-address principal))
  (match (map-get? verifier-by-principal { verifier-address: verifier-address })
    verifier-data (ok (map-get? verifiers { verifier-id: (get verifier-id verifier-data) }))
    (ok none)
  )
)

(define-read-only (get-verifier-history (verifier-id uint) (index uint))
  (match (map-get? verifier-history { verifier-id: verifier-id, index: index })
    history-data (get-verification (get verification-id history-data))
    (ok none)
  )
)

(define-read-only (get-batch-verification (batch-id uint))
  (ok (map-get? batch-verifications { batch-id: batch-id }))
)

(define-read-only (get-batch-verification-item (batch-id uint) (item-index uint))
  (ok (map-get? batch-verification-items { batch-id: batch-id, item-index: item-index }))
)

(define-read-only (get-audit-log (log-id uint))
  (ok (map-get? audit-logs { log-id: log-id }))
)

(define-read-only (get-selective-disclosure (disclosure-id uint))
  (ok (map-get? selective-disclosures { disclosure-id: disclosure-id }))
)

(define-read-only (is-disclosure-active (disclosure-id uint))
  (match (map-get? selective-disclosures { disclosure-id: disclosure-id })
    disclosure (ok (and (get active disclosure) (< stacks-block-height (get expiry-block disclosure))))
    (ok false)
  )
)

(define-read-only (get-verification-counter)
  (ok (var-get verification-counter))
)

(define-read-only (get-verifier-counter)
  (ok (var-get verifier-counter))
)

(define-read-only (get-batch-limit)
  (ok (var-get batch-verification-limit))
)

;; title: verification-gateway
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

