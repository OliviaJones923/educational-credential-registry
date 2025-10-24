;; Educational Credential Issuer Contract
;; Enables educational institutions to issue tamper-proof digital credentials

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-authorized (err u100))
(define-constant err-credential-exists (err u101))
(define-constant err-credential-not-found (err u102))
(define-constant err-invalid-institution (err u103))
(define-constant err-already-revoked (err u104))
(define-constant err-invalid-credential-type (err u105))
(define-constant err-invalid-metadata (err u106))

;; Data Variables
(define-data-var credential-counter uint u0)
(define-data-var institution-counter uint u0)

;; Credential Types
(define-constant CREDENTIAL-TYPE-DEGREE u1)
(define-constant CREDENTIAL-TYPE-DIPLOMA u2)
(define-constant CREDENTIAL-TYPE-CERTIFICATE u3)
(define-constant CREDENTIAL-TYPE-TRANSCRIPT u4)
(define-constant CREDENTIAL-TYPE-MICRO-CREDENTIAL u5)
(define-constant CREDENTIAL-TYPE-BADGE u6)

;; Data Maps
(define-map institutions
  { institution-id: uint }
  {
    name: (string-ascii 100),
    admin: principal,
    active: bool,
    total-issued: uint,
    created-at: uint
  }
)

(define-map institution-by-principal
  { admin: principal }
  { institution-id: uint }
)

(define-map credentials
  { credential-id: uint }
  {
    institution-id: uint,
    student: principal,
    credential-type: uint,
    program-name: (string-ascii 100),
    issue-date: uint,
    completion-date: uint,
    metadata-hash: (buff 32),
    revoked: bool,
    revocation-reason: (optional (string-ascii 200)),
    honors: (optional (string-ascii 50)),
    gpa: (optional uint)
  }
)

(define-map student-credentials
  { student: principal, index: uint }
  { credential-id: uint }
)

(define-map student-credential-count
  { student: principal }
  { count: uint }
)

(define-map credential-templates
  { template-id: uint }
  {
    institution-id: uint,
    template-name: (string-ascii 100),
    credential-type: uint,
    required-fields: (list 10 (string-ascii 30)),
    active: bool
  }
)

(define-map micro-credentials
  { credential-id: uint }
  {
    skill-name: (string-ascii 100),
    learning-outcomes: (string-ascii 500),
    competency-level: uint,
    course-hours: uint
  }
)

;; Private Functions
(define-private (is-valid-credential-type (cred-type uint))
  (or
    (is-eq cred-type CREDENTIAL-TYPE-DEGREE)
    (is-eq cred-type CREDENTIAL-TYPE-DIPLOMA)
    (is-eq cred-type CREDENTIAL-TYPE-CERTIFICATE)
    (is-eq cred-type CREDENTIAL-TYPE-TRANSCRIPT)
    (is-eq cred-type CREDENTIAL-TYPE-MICRO-CREDENTIAL)
    (is-eq cred-type CREDENTIAL-TYPE-BADGE)
  )
)

(define-private (increment-credential-counter)
  (let ((current (var-get credential-counter)))
    (var-set credential-counter (+ current u1))
    current
  )
)

(define-private (increment-institution-counter)
  (let ((current (var-get institution-counter)))
    (var-set institution-counter (+ current u1))
    current
  )
)

;; Public Functions - Institution Management
(define-public (register-institution (name (string-ascii 100)))
  (let
    (
      (institution-id (increment-institution-counter))
      (existing (map-get? institution-by-principal { admin: tx-sender }))
    )
    (asserts! (is-none existing) err-not-authorized)
    (map-set institutions
      { institution-id: institution-id }
      {
        name: name,
        admin: tx-sender,
        active: true,
        total-issued: u0,
        created-at: stacks-block-height
      }
    )
    (map-set institution-by-principal
      { admin: tx-sender }
      { institution-id: institution-id }
    )
    (ok institution-id)
  )
)

(define-public (update-institution-status (institution-id uint) (active bool))
  (let
    (
      (institution (unwrap! (map-get? institutions { institution-id: institution-id }) err-invalid-institution))
    )
    (asserts! (is-eq tx-sender contract-owner) err-not-authorized)
    (map-set institutions
      { institution-id: institution-id }
      (merge institution { active: active })
    )
    (ok true)
  )
)

;; Public Functions - Credential Issuance
(define-public (issue-credential
  (student principal)
  (credential-type uint)
  (program-name (string-ascii 100))
  (completion-date uint)
  (metadata-hash (buff 32))
  (honors (optional (string-ascii 50)))
  (gpa (optional uint))
)
  (let
    (
      (institution-data (unwrap! (map-get? institution-by-principal { admin: tx-sender }) err-not-authorized))
      (institution-id (get institution-id institution-data))
      (institution (unwrap! (map-get? institutions { institution-id: institution-id }) err-invalid-institution))
      (credential-id (increment-credential-counter))
      (student-cred-count (default-to { count: u0 } (map-get? student-credential-count { student: student })))
      (current-count (get count student-cred-count))
    )
    (asserts! (get active institution) err-not-authorized)
    (asserts! (is-valid-credential-type credential-type) err-invalid-credential-type)
    
    (map-set credentials
      { credential-id: credential-id }
      {
        institution-id: institution-id,
        student: student,
        credential-type: credential-type,
        program-name: program-name,
        issue-date: stacks-block-height,
        completion-date: completion-date,
        metadata-hash: metadata-hash,
        revoked: false,
        revocation-reason: none,
        honors: honors,
        gpa: gpa
      }
    )
    
    (map-set student-credentials
      { student: student, index: current-count }
      { credential-id: credential-id }
    )
    
    (map-set student-credential-count
      { student: student }
      { count: (+ current-count u1) }
    )
    
    (map-set institutions
      { institution-id: institution-id }
      (merge institution { total-issued: (+ (get total-issued institution) u1) })
    )
    
    (ok credential-id)
  )
)

(define-public (issue-micro-credential
  (student principal)
  (skill-name (string-ascii 100))
  (learning-outcomes (string-ascii 500))
  (competency-level uint)
  (course-hours uint)
  (metadata-hash (buff 32))
)
  (let
    (
      (credential-id (try! (issue-credential
        student
        CREDENTIAL-TYPE-MICRO-CREDENTIAL
        skill-name
        stacks-block-height
        metadata-hash
        none
        none
      )))
    )
    (map-set micro-credentials
      { credential-id: credential-id }
      {
        skill-name: skill-name,
        learning-outcomes: learning-outcomes,
        competency-level: competency-level,
        course-hours: course-hours
      }
    )
    (ok credential-id)
  )
)

;; Public Functions - Credential Revocation
(define-public (revoke-credential (credential-id uint) (reason (string-ascii 200)))
  (let
    (
      (credential (unwrap! (map-get? credentials { credential-id: credential-id }) err-credential-not-found))
      (institution-data (unwrap! (map-get? institution-by-principal { admin: tx-sender }) err-not-authorized))
      (institution-id (get institution-id institution-data))
    )
    (asserts! (is-eq (get institution-id credential) institution-id) err-not-authorized)
    (asserts! (not (get revoked credential)) err-already-revoked)
    
    (map-set credentials
      { credential-id: credential-id }
      (merge credential {
        revoked: true,
        revocation-reason: (some reason)
      })
    )
    (ok true)
  )
)

;; Read-Only Functions
(define-read-only (get-credential (credential-id uint))
  (ok (map-get? credentials { credential-id: credential-id }))
)

(define-read-only (get-institution (institution-id uint))
  (ok (map-get? institutions { institution-id: institution-id }))
)

(define-read-only (get-institution-by-admin (admin principal))
  (match (map-get? institution-by-principal { admin: admin })
    institution-data (ok (map-get? institutions { institution-id: (get institution-id institution-data) }))
    (ok none)
  )
)

(define-read-only (get-student-credential-count (student principal))
  (ok (default-to { count: u0 } (map-get? student-credential-count { student: student })))
)

(define-read-only (get-student-credential-at-index (student principal) (index uint))
  (match (map-get? student-credentials { student: student, index: index })
    cred-data (get-credential (get credential-id cred-data))
    (ok none)
  )
)

(define-read-only (get-micro-credential-details (credential-id uint))
  (ok (map-get? micro-credentials { credential-id: credential-id }))
)

(define-read-only (is-credential-valid (credential-id uint))
  (match (map-get? credentials { credential-id: credential-id })
    credential (ok (not (get revoked credential)))
    err-credential-not-found
  )
)

(define-read-only (get-credential-counter)
  (ok (var-get credential-counter))
)

(define-read-only (get-institution-counter)
  (ok (var-get institution-counter))
)

;; title: credential-issuer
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

