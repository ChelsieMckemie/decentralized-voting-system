;; Voter Registry Smart Contract
;; Manages voter registration, eligibility verification, and authentication
;; Prevents double-voting through cryptographic mechanisms

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-registered (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-not-eligible (err u103))
(define-constant err-already-voted (err u104))
(define-constant err-invalid-status (err u105))
(define-constant err-voter-not-found (err u106))
(define-constant err-election-not-found (err u107))
(define-constant err-election-closed (err u108))

;; Voter status constants
(define-constant status-pending u0)
(define-constant status-approved u1)
(define-constant status-rejected u2)
(define-constant status-suspended u3)

;; Data Variables
(define-data-var total-registered-voters uint u0)
(define-data-var total-approved-voters uint u0)
(define-data-var registration-open bool true)

;; Data Maps

;; Voter information storage
(define-map voters
  principal
  {
    registered-at: uint,
    status: uint,
    verification-hash: (buff 32),
    eligibility-score: uint,
    last-updated: uint
  }
)

;; Voting records per election
(define-map voting-records
  { voter: principal, election-id: uint }
  {
    voted-at: uint,
    vote-hash: (buff 32)
  }
)

;; Election registry
(define-map elections
  uint
  {
    created-at: uint,
    active: bool,
    total-votes: uint,
    minimum-eligibility: uint
  }
)

;; Counter for election IDs
(define-data-var election-counter uint u0)

;; Read-only functions

;; Get voter information
(define-read-only (get-voter-info (voter principal))
  (map-get? voters voter)
)

;; Check if voter is registered
(define-read-only (is-registered (voter principal))
  (is-some (map-get? voters voter))
)

;; Check if voter is eligible
(define-read-only (is-eligible (voter principal))
  (match (map-get? voters voter)
    voter-data (is-eq (get status voter-data) status-approved)
    false
  )
)

;; Check if voter has voted in specific election
(define-read-only (has-voted (voter principal) (election-id uint))
  (is-some (map-get? voting-records { voter: voter, election-id: election-id }))
)

;; Get total registered voters
(define-read-only (get-total-registered)
  (var-get total-registered-voters)
)

;; Get total approved voters
(define-read-only (get-total-approved)
  (var-get total-approved-voters)
)

;; Get registration status
(define-read-only (get-registration-status)
  (var-get registration-open)
)

;; Get election info
(define-read-only (get-election-info (election-id uint))
  (map-get? elections election-id)
)

;; Get voting record
(define-read-only (get-voting-record (voter principal) (election-id uint))
  (map-get? voting-records { voter: voter, election-id: election-id })
)

;; Public functions

;; Register new voter
(define-public (register-voter (verification-hash (buff 32)))
  (let
    (
      (voter tx-sender)
      (current-block stacks-block-height)
    )
    ;; Check if registration is open
    (asserts! (var-get registration-open) err-invalid-status)
    
    ;; Check if voter is not already registered
    (asserts! (is-none (map-get? voters voter)) err-already-registered)
    
    ;; Register voter with pending status
    (map-set voters voter
      {
        registered-at: current-block,
        status: status-pending,
        verification-hash: verification-hash,
        eligibility-score: u0,
        last-updated: current-block
      }
    )
    
    ;; Increment total registered voters
    (var-set total-registered-voters (+ (var-get total-registered-voters) u1))
    
    (ok true)
  )
)

;; Approve voter (owner only)
(define-public (approve-voter (voter principal) (eligibility-score uint))
  (let
    (
      (voter-data (unwrap! (map-get? voters voter) err-voter-not-found))
      (current-block stacks-block-height)
    )
    ;; Only contract owner can approve
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Voter must be in pending status
    (asserts! (is-eq (get status voter-data) status-pending) err-invalid-status)
    
    ;; Update voter status to approved
    (map-set voters voter
      (merge voter-data {
        status: status-approved,
        eligibility-score: eligibility-score,
        last-updated: current-block
      })
    )
    
    ;; Increment approved voters count
    (var-set total-approved-voters (+ (var-get total-approved-voters) u1))
    
    (ok true)
  )
)

;; Reject voter (owner only)
(define-public (reject-voter (voter principal))
  (let
    (
      (voter-data (unwrap! (map-get? voters voter) err-voter-not-found))
      (current-block stacks-block-height)
    )
    ;; Only contract owner can reject
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Update voter status to rejected
    (map-set voters voter
      (merge voter-data {
        status: status-rejected,
        last-updated: current-block
      })
    )
    
    (ok true)
  )
)

;; Suspend voter (owner only)
(define-public (suspend-voter (voter principal))
  (let
    (
      (voter-data (unwrap! (map-get? voters voter) err-voter-not-found))
      (current-block stacks-block-height)
      (was-approved (is-eq (get status voter-data) status-approved))
    )
    ;; Only contract owner can suspend
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Update voter status to suspended
    (map-set voters voter
      (merge voter-data {
        status: status-suspended,
        last-updated: current-block
      })
    )
    
    ;; Decrement approved voters if was approved
    (if was-approved
      (var-set total-approved-voters (- (var-get total-approved-voters) u1))
      true
    )
    
    (ok true)
  )
)

;; Create new election (owner only)
(define-public (create-election (minimum-eligibility uint))
  (let
    (
      (election-id (+ (var-get election-counter) u1))
      (current-block stacks-block-height)
    )
    ;; Only contract owner can create elections
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Create election
    (map-set elections election-id
      {
        created-at: current-block,
        active: true,
        total-votes: u0,
        minimum-eligibility: minimum-eligibility
      }
    )
    
    ;; Increment election counter
    (var-set election-counter election-id)
    
    (ok election-id)
  )
)

;; Close election (owner only)
(define-public (close-election (election-id uint))
  (let
    (
      (election-data (unwrap! (map-get? elections election-id) err-election-not-found))
    )
    ;; Only contract owner can close elections
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Update election status
    (map-set elections election-id
      (merge election-data { active: false })
    )
    
    (ok true)
  )
)

;; Record vote
(define-public (record-vote (election-id uint) (vote-hash (buff 32)))
  (let
    (
      (voter tx-sender)
      (voter-data (unwrap! (map-get? voters voter) err-not-registered))
      (election-data (unwrap! (map-get? elections election-id) err-election-not-found))
      (current-block stacks-block-height)
    )
    ;; Check voter is eligible
    (asserts! (is-eq (get status voter-data) status-approved) err-not-eligible)
    
    ;; Check election is active
    (asserts! (get active election-data) err-election-closed)
    
    ;; Check voter meets minimum eligibility for this election
    (asserts! (>= (get eligibility-score voter-data) (get minimum-eligibility election-data)) err-not-eligible)
    
    ;; Check voter hasn't already voted
    (asserts! (is-none (map-get? voting-records { voter: voter, election-id: election-id })) err-already-voted)
    
    ;; Record the vote
    (map-set voting-records
      { voter: voter, election-id: election-id }
      {
        voted-at: current-block,
        vote-hash: vote-hash
      }
    )
    
    ;; Increment election vote count
    (map-set elections election-id
      (merge election-data {
        total-votes: (+ (get total-votes election-data) u1)
      })
    )
    
    (ok true)
  )
)

;; Toggle registration status (owner only)
(define-public (toggle-registration)
  (begin
    ;; Only contract owner can toggle
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Toggle registration status
    (var-set registration-open (not (var-get registration-open)))
    
    (ok (var-get registration-open))
  )
)

;; Update voter verification hash (voter only)
(define-public (update-verification-hash (new-hash (buff 32)))
  (let
    (
      (voter tx-sender)
      (voter-data (unwrap! (map-get? voters voter) err-not-registered))
      (current-block stacks-block-height)
    )
    ;; Update verification hash
    (map-set voters voter
      (merge voter-data {
        verification-hash: new-hash,
        last-updated: current-block
      })
    )
    
    (ok true)
  )
)

;; title: voter-registry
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

