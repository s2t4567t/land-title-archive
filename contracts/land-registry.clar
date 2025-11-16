;; Blockchain-Verified Land Title Archive
;; Immutable proof of ownership for rural or disputed lands

;; Constants for error handling
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-LAND-NOT-FOUND (err u101))
(define-constant ERR-LAND-ALREADY-REGISTERED (err u102))
(define-constant ERR-INVALID-COORDINATES (err u103))
(define-constant ERR-INVALID-AREA (err u104))
(define-constant ERR-TRANSFER-NOT-APPROVED (err u105))
(define-constant ERR-ALREADY-APPROVED (err u106))
(define-constant ERR-DISPUTE-ALREADY-EXISTS (err u107))
(define-constant ERR-DISPUTE-NOT-FOUND (err u108))
(define-constant ERR-INVALID-RESOLUTION (err u109))
(define-constant ERR-CANNOT-DISPUTE-OWN-LAND (err u110))
(define-constant ERR-DOCUMENT-NOT-FOUND (err u111))
(define-constant ERR-INVALID-STATUS (err u112))
(define-constant ERR-BOUNDARY-OVERLAP (err u113))

;; Contract owner
(define-data-var contract-owner principal tx-sender)
(define-data-var land-counter uint u0)
(define-data-var dispute-counter uint u0)
(define-data-var document-counter uint u0)

;; Land status types
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-DISPUTED u2)
(define-constant STATUS-PENDING-TRANSFER u3)
(define-constant STATUS-ARCHIVED u4)

;; Dispute status types
(define-constant DISPUTE-OPEN u1)
(define-constant DISPUTE-INVESTIGATING u2)
(define-constant DISPUTE-RESOLVED u3)
(define-constant DISPUTE-DISMISSED u4)

;; Main land title record
(define-map land-titles
  { land-id: uint }
  {
    owner: principal,
    latitude: int,
    longitude: int,
    area-sqm: uint,
    region: (string-ascii 100),
    description: (string-utf8 500),
    registration-date: uint,
    last-updated: uint,
    status: uint,
    verification-hash: (buff 32),
    surveyor-id: (string-ascii 50),
    tax-id: (string-ascii 50)
  }
)

;; Land boundary coordinates (supports polygon boundaries)
(define-map land-boundaries
  { land-id: uint, point-index: uint }
  {
    latitude: int,
    longitude: int
  }
)

;; Transfer approvals
(define-map transfer-approvals
  { land-id: uint }
  {
    from-owner: principal,
    to-owner: principal,
    approved-at: uint,
    conditions: (string-utf8 300),
    witness-1: (optional principal),
    witness-2: (optional principal)
  }
)

;; Dispute records
(define-map land-disputes
  { dispute-id: uint }
  {
    land-id: uint,
    filed-by: principal,
    filed-against: principal,
    filed-at: uint,
    dispute-type: (string-ascii 50),
    description: (string-utf8 500),
    status: uint,
    resolved-at: (optional uint),
    resolution: (optional (string-utf8 500)),
    arbitrator: (optional principal)
  }
)

;; Supporting documents
(define-map land-documents
  { document-id: uint }
  {
    land-id: uint,
    document-type: (string-ascii 50),
    document-hash: (buff 32),
    uploaded-by: principal,
    uploaded-at: uint,
    description: (string-utf8 300),
    verified: bool
  }
)

;; Historical ownership chain
(define-map ownership-history
  { land-id: uint, history-index: uint }
  {
    previous-owner: principal,
    new-owner: principal,
    transfer-date: uint,
    transfer-type: (string-ascii 30),
    recorded-by: principal
  }
)

;; Index maps for efficient lookups
(define-map owner-land-index
  { owner: principal, land-id: uint }
  { exists: bool }
)

(define-map region-land-index
  { region: (string-ascii 100), land-id: uint }
  { exists: bool }
)

(define-map land-dispute-count
  { land-id: uint }
  { count: uint }
)

(define-map land-history-count
  { land-id: uint }
  { count: uint }
)

;; Read-only functions

(define-read-only (get-land-title (land-id uint))
  (map-get? land-titles { land-id: land-id })
)

(define-read-only (get-land-boundary (land-id uint) (point-index uint))
  (map-get? land-boundaries { land-id: land-id, point-index: point-index })
)

(define-read-only (get-transfer-approval (land-id uint))
  (map-get? transfer-approvals { land-id: land-id })
)

(define-read-only (get-dispute (dispute-id uint))
  (map-get? land-disputes { dispute-id: dispute-id })
)

(define-read-only (get-document (document-id uint))
  (map-get? land-documents { document-id: document-id })
)

(define-read-only (get-ownership-history (land-id uint) (history-index uint))
  (map-get? ownership-history { land-id: land-id, history-index: history-index })
)

(define-read-only (get-land-counter)
  (var-get land-counter)
)

(define-read-only (get-dispute-counter)
  (var-get dispute-counter)
)

(define-read-only (get-document-counter)
  (var-get document-counter)
)

(define-read-only (is-land-owner (land-id uint) (user principal))
  (match (map-get? land-titles { land-id: land-id })
    land-data (is-eq (get owner land-data) user)
    false
  )
)

(define-read-only (get-contract-owner)
  (var-get contract-owner)
)

;; Private helper functions

(define-private (is-contract-owner)
  (is-eq tx-sender (var-get contract-owner))
)

(define-private (validate-coordinates (lat int) (lon int))
  (and 
    (and (>= lat -90000000) (<= lat 90000000))
    (and (>= lon -180000000) (<= lon 180000000))
  )
)

;; Public functions

(define-public (register-land-title
    (latitude int)
    (longitude int)
    (area-sqm uint)
    (region (string-ascii 100))
    (description (string-utf8 500))
    (verification-hash (buff 32))
    (surveyor-id (string-ascii 50))
    (tax-id (string-ascii 50))
  )
  (let
    (
      (new-land-id (+ (var-get land-counter) u1))
    )
    (asserts! (validate-coordinates latitude longitude) ERR-INVALID-COORDINATES)
    (asserts! (> area-sqm u0) ERR-INVALID-AREA)
    
    (map-set land-titles
      { land-id: new-land-id }
      {
        owner: tx-sender,
        latitude: latitude,
        longitude: longitude,
        area-sqm: area-sqm,
        region: region,
        description: description,
        registration-date: stacks-block-height,
        last-updated: stacks-block-height,
        status: STATUS-ACTIVE,
        verification-hash: verification-hash,
        surveyor-id: surveyor-id,
        tax-id: tax-id
      }
    )
    
    (map-set owner-land-index
      { owner: tx-sender, land-id: new-land-id }
      { exists: true }
    )
    
    (map-set region-land-index
      { region: region, land-id: new-land-id }
      { exists: true }
    )
    
    (map-set land-history-count
      { land-id: new-land-id }
      { count: u0 }
    )
    
    (map-set land-dispute-count
      { land-id: new-land-id }
      { count: u0 }
    )
    
    (var-set land-counter new-land-id)
    (ok new-land-id)
  )
)

(define-public (add-boundary-point
    (land-id uint)
    (point-index uint)
    (latitude int)
    (longitude int)
  )
  (let
    (
      (land-data (unwrap! (map-get? land-titles { land-id: land-id }) ERR-LAND-NOT-FOUND))
    )
    (asserts! (is-eq (get owner land-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (validate-coordinates latitude longitude) ERR-INVALID-COORDINATES)
    
    (map-set land-boundaries
      { land-id: land-id, point-index: point-index }
      {
        latitude: latitude,
        longitude: longitude
      }
    )
    (ok true)
  )
)

(define-public (approve-transfer
    (land-id uint)
    (to-owner principal)
    (conditions (string-utf8 300))
    (witness-1 (optional principal))
    (witness-2 (optional principal))
  )
  (let
    (
      (land-data (unwrap! (map-get? land-titles { land-id: land-id }) ERR-LAND-NOT-FOUND))
    )
    (asserts! (is-eq (get owner land-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status land-data) STATUS-ACTIVE) ERR-INVALID-STATUS)
    
    (map-set transfer-approvals
      { land-id: land-id }
      {
        from-owner: tx-sender,
        to-owner: to-owner,
        approved-at: stacks-block-height,
        conditions: conditions,
        witness-1: witness-1,
        witness-2: witness-2
      }
    )
    
    (map-set land-titles
      { land-id: land-id }
      (merge land-data { status: STATUS-PENDING-TRANSFER, last-updated: stacks-block-height })
    )
    
    (ok true)
  )
)

(define-public (execute-transfer (land-id uint))
  (let
    (
      (land-data (unwrap! (map-get? land-titles { land-id: land-id }) ERR-LAND-NOT-FOUND))
      (transfer-data (unwrap! (map-get? transfer-approvals { land-id: land-id }) ERR-TRANSFER-NOT-APPROVED))
      (history-count-data (unwrap! (map-get? land-history-count { land-id: land-id }) ERR-LAND-NOT-FOUND))
      (new-history-index (+ (get count history-count-data) u1))
    )
    (asserts! (is-eq tx-sender (get to-owner transfer-data)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status land-data) STATUS-PENDING-TRANSFER) ERR-INVALID-STATUS)
    
    (map-set ownership-history
      { land-id: land-id, history-index: new-history-index }
      {
        previous-owner: (get from-owner transfer-data),
        new-owner: tx-sender,
        transfer-date: stacks-block-height,
        transfer-type: "approved-transfer",
        recorded-by: tx-sender
      }
    )
    
    (map-set land-history-count
      { land-id: land-id }
      { count: new-history-index }
    )
    
    (map-delete owner-land-index
      { owner: (get from-owner transfer-data), land-id: land-id }
    )
    
    (map-set owner-land-index
      { owner: tx-sender, land-id: land-id }
      { exists: true }
    )
    
    (map-set land-titles
      { land-id: land-id }
      (merge land-data { 
        owner: tx-sender, 
        status: STATUS-ACTIVE, 
        last-updated: stacks-block-height 
      })
    )
    
    (map-delete transfer-approvals { land-id: land-id })
    (ok true)
  )
)

(define-public (file-dispute
    (land-id uint)
    (dispute-type (string-ascii 50))
    (description (string-utf8 500))
  )
  (let
    (
      (land-data (unwrap! (map-get? land-titles { land-id: land-id }) ERR-LAND-NOT-FOUND))
      (new-dispute-id (+ (var-get dispute-counter) u1))
      (dispute-count-data (unwrap! (map-get? land-dispute-count { land-id: land-id }) ERR-LAND-NOT-FOUND))
    )
    (asserts! (not (is-eq tx-sender (get owner land-data))) ERR-CANNOT-DISPUTE-OWN-LAND)
    
    (map-set land-disputes
      { dispute-id: new-dispute-id }
      {
        land-id: land-id,
        filed-by: tx-sender,
        filed-against: (get owner land-data),
        filed-at: stacks-block-height,
        dispute-type: dispute-type,
        description: description,
        status: DISPUTE-OPEN,
        resolved-at: none,
        resolution: none,
        arbitrator: none
      }
    )
    
    (map-set land-dispute-count
      { land-id: land-id }
      { count: (+ (get count dispute-count-data) u1) }
    )
    
    (map-set land-titles
      { land-id: land-id }
      (merge land-data { status: STATUS-DISPUTED, last-updated: stacks-block-height })
    )
    
    (var-set dispute-counter new-dispute-id)
    (ok new-dispute-id)
  )
)

(define-public (resolve-dispute
    (dispute-id uint)
    (resolution (string-utf8 500))
    (new-status uint)
  )
  (let
    (
      (dispute-data (unwrap! (map-get? land-disputes { dispute-id: dispute-id }) ERR-DISPUTE-NOT-FOUND))
      (land-data (unwrap! (map-get? land-titles { land-id: (get land-id dispute-data) }) ERR-LAND-NOT-FOUND))
    )
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (or (is-eq new-status DISPUTE-RESOLVED) (is-eq new-status DISPUTE-DISMISSED)) ERR-INVALID-RESOLUTION)
    
    (map-set land-disputes
      { dispute-id: dispute-id }
      (merge dispute-data {
        status: new-status,
        resolved-at: (some stacks-block-height),
        resolution: (some resolution),
        arbitrator: (some tx-sender)
      })
    )
    
    (map-set land-titles
      { land-id: (get land-id dispute-data) }
      (merge land-data { status: STATUS-ACTIVE, last-updated: stacks-block-height })
    )
    
    (ok true)
  )
)

(define-public (upload-document
    (land-id uint)
    (document-type (string-ascii 50))
    (document-hash (buff 32))
    (description (string-utf8 300))
  )
  (let
    (
      (land-data (unwrap! (map-get? land-titles { land-id: land-id }) ERR-LAND-NOT-FOUND))
      (new-document-id (+ (var-get document-counter) u1))
    )
    (asserts! (is-eq (get owner land-data) tx-sender) ERR-NOT-AUTHORIZED)
    
    (map-set land-documents
      { document-id: new-document-id }
      {
        land-id: land-id,
        document-type: document-type,
        document-hash: document-hash,
        uploaded-by: tx-sender,
        uploaded-at: stacks-block-height,
        description: description,
        verified: false
      }
    )
    
    (var-set document-counter new-document-id)
    (ok new-document-id)
  )
)

(define-public (verify-document (document-id uint))
  (let
    (
      (document-data (unwrap! (map-get? land-documents { document-id: document-id }) ERR-DOCUMENT-NOT-FOUND))
    )
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    
    (map-set land-documents
      { document-id: document-id }
      (merge document-data { verified: true })
    )
    (ok true)
  )
)

(define-public (update-land-description
    (land-id uint)
    (new-description (string-utf8 500))
  )
  (let
    (
      (land-data (unwrap! (map-get? land-titles { land-id: land-id }) ERR-LAND-NOT-FOUND))
    )
    (asserts! (is-eq (get owner land-data) tx-sender) ERR-NOT-AUTHORIZED)
    
    (map-set land-titles
      { land-id: land-id }
      (merge land-data { description: new-description, last-updated: stacks-block-height })
    )
    (ok true)
  )
)

(define-public (archive-land-title (land-id uint))
  (let
    (
      (land-data (unwrap! (map-get? land-titles { land-id: land-id }) ERR-LAND-NOT-FOUND))
    )
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    
    (map-set land-titles
      { land-id: land-id }
      (merge land-data { status: STATUS-ARCHIVED, last-updated: stacks-block-height })
    )
    (ok true)
  )
)

(define-public (set-contract-owner (new-owner principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (var-set contract-owner new-owner)
    (ok true)
  )
)

;; title: land-registry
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

