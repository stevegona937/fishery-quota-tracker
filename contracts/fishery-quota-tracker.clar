;; Fishery Catch Quota Tracking System
;; A decentralized system for managing fishing quotas and preventing overfishing

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-quota (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-vessel-suspended (err u105))
(define-constant err-season-closed (err u106))
(define-constant err-unauthorized (err u107))
(define-constant err-invalid-species (err u108))
(define-constant err-vessel-not-found (err u109))
(define-constant err-season-not-active (err u110))
(define-constant err-catch-not-found (err u111))
(define-constant err-already-verified (err u112))
(define-constant err-transfer-failed (err u113))

;; Data Variables
(define-data-var vessel-id-nonce uint u0)
(define-data-var catch-id-nonce uint u0)
(define-data-var season-id-nonce uint u0)

;; Data Maps

;; Vessel Registry
(define-map vessels
  { vessel-id: uint }
  {
    operator: principal,
    vessel-name: (string-ascii 50),
    registration-date: uint,
    license-status: (string-ascii 20),
    total-catches: uint
  }
)

;; Vessel operator lookup
(define-map vessel-operators
  { operator: principal }
  { vessel-id: uint }
)

;; Quota balances per vessel per species per season
(define-map quota-balances
  { vessel-id: uint, species-code: (string-ascii 10), season-id: uint }
  { balance: uint }
)

;; Season definitions
(define-map fishing-seasons
  { season-id: uint }
  {
    species-code: (string-ascii 10),
    start-block: uint,
    end-block: uint,
    total-quota: uint,
    remaining-quota: uint,
    is-active: bool
  }
)

;; Catch records
(define-map catch-records
  { catch-id: uint }
  {
    vessel-id: uint,
    species-code: (string-ascii 10),
    weight: uint,
    catch-block: uint,
    location-zone: (string-ascii 30),
    season-id: uint,
    verified: bool,
    verifier: (optional principal)
  }
)

;; Species registry
(define-map species-registry
  { species-code: (string-ascii 10) }
  {
    species-name: (string-ascii 50),
    min-size: uint,
    max-daily-catch: uint,
    registered: bool
  }
)

;; Quota transfer records
(define-map quota-transfers
  { transfer-id: uint }
  {
    from-vessel: uint,
    to-vessel: uint,
    species-code: (string-ascii 10),
    amount: uint,
    season-id: uint,
    transfer-block: uint
  }
)

(define-data-var transfer-id-nonce uint u0)

;; Vessel statistics
(define-map vessel-season-stats
  { vessel-id: uint, season-id: uint }
  {
    total-caught: uint,
    catch-count: uint,
    last-catch-block: uint
  }
)

;; Private Functions

(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (is-vessel-operator (vessel-id uint))
  (match (map-get? vessels { vessel-id: vessel-id })
    vessel-data (is-eq tx-sender (get operator vessel-data))
    false
  )
)

(define-private (is-vessel-active (vessel-id uint))
  (match (map-get? vessels { vessel-id: vessel-id })
    vessel-data (is-eq (get license-status vessel-data) "active")
    false
  )
)

(define-private (is-season-active (season-id uint))
  (match (map-get? fishing-seasons { season-id: season-id })
    season-data 
      (and 
        (get is-active season-data)
        (>= stacks-block-height (get start-block season-data))
        (<= stacks-block-height (get end-block season-data))
      )
    false
  )
)

(define-private (species-exists (species-code (string-ascii 10)))
  (match (map-get? species-registry { species-code: species-code })
    species-data (get registered species-data)
    false
  )
)

;; Public Functions

;; Register a new species
(define-public (register-species 
    (species-code (string-ascii 10))
    (species-name (string-ascii 50))
    (min-size uint)
    (max-daily-catch uint)
  )
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (is-none (map-get? species-registry { species-code: species-code })) err-already-exists)
    (ok (map-set species-registry
      { species-code: species-code }
      {
        species-name: species-name,
        min-size: min-size,
        max-daily-catch: max-daily-catch,
        registered: true
      }
    ))
  )
)

;; Register a new fishing vessel
(define-public (register-vessel 
    (operator principal)
    (vessel-name (string-ascii 50))
  )
  (let
    (
      (new-vessel-id (+ (var-get vessel-id-nonce) u1))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (is-none (map-get? vessel-operators { operator: operator })) err-already-exists)
    (map-set vessels
      { vessel-id: new-vessel-id }
      {
        operator: operator,
        vessel-name: vessel-name,
        registration-date: stacks-block-height,
        license-status: "active",
        total-catches: u0
      }
    )
    (map-set vessel-operators
      { operator: operator }
      { vessel-id: new-vessel-id }
    )
    (var-set vessel-id-nonce new-vessel-id)
    (ok new-vessel-id)
  )
)

;; Update vessel license status
(define-public (update-vessel-status 
    (vessel-id uint)
    (new-status (string-ascii 20))
  )
  (let
    (
      (vessel-data (unwrap! (map-get? vessels { vessel-id: vessel-id }) err-vessel-not-found))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (ok (map-set vessels
      { vessel-id: vessel-id }
      (merge vessel-data { license-status: new-status })
    ))
  )
)

;; Initialize a new fishing season
(define-public (initialize-season
    (species-code (string-ascii 10))
    (start-block uint)
    (end-block uint)
    (total-quota uint)
  )
  (let
    (
      (new-season-id (+ (var-get season-id-nonce) u1))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (species-exists species-code) err-invalid-species)
    (asserts! (> total-quota u0) err-invalid-amount)
    (asserts! (> end-block start-block) err-invalid-amount)
    (map-set fishing-seasons
      { season-id: new-season-id }
      {
        species-code: species-code,
        start-block: start-block,
        end-block: end-block,
        total-quota: total-quota,
        remaining-quota: total-quota,
        is-active: true
      }
    )
    (var-set season-id-nonce new-season-id)
    (ok new-season-id)
  )
)

;; Issue quota to a vessel for a specific season
(define-public (issue-quota
    (vessel-id uint)
    (species-code (string-ascii 10))
    (season-id uint)
    (amount uint)
  )
  (let
    (
      (season-data (unwrap! (map-get? fishing-seasons { season-id: season-id }) err-not-found))
      (current-balance (default-to u0 (get balance (map-get? quota-balances 
        { vessel-id: vessel-id, species-code: species-code, season-id: season-id }))))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (is-some (map-get? vessels { vessel-id: vessel-id })) err-vessel-not-found)
    (asserts! (>= (get remaining-quota season-data) amount) err-insufficient-quota)
    (asserts! (> amount u0) err-invalid-amount)
    (map-set quota-balances
      { vessel-id: vessel-id, species-code: species-code, season-id: season-id }
      { balance: (+ current-balance amount) }
    )
    (map-set fishing-seasons
      { season-id: season-id }
      (merge season-data { remaining-quota: (- (get remaining-quota season-data) amount) })
    )
    (ok true)
  )
)

;; Report a catch
(define-public (report-catch
    (species-code (string-ascii 10))
    (weight uint)
    (location-zone (string-ascii 30))
    (season-id uint)
  )
  (let
    (
      (vessel-lookup (unwrap! (map-get? vessel-operators { operator: tx-sender }) err-unauthorized))
      (vessel-id (get vessel-id vessel-lookup))
      (vessel-data (unwrap! (map-get? vessels { vessel-id: vessel-id }) err-vessel-not-found))
      (quota-balance (unwrap! (map-get? quota-balances 
        { vessel-id: vessel-id, species-code: species-code, season-id: season-id }) err-insufficient-quota))
      (new-catch-id (+ (var-get catch-id-nonce) u1))
      (current-stats (default-to 
        { total-caught: u0, catch-count: u0, last-catch-block: u0 }
        (map-get? vessel-season-stats { vessel-id: vessel-id, season-id: season-id })))
    )
    (asserts! (is-vessel-active vessel-id) err-vessel-suspended)
    (asserts! (is-season-active season-id) err-season-not-active)
    (asserts! (>= (get balance quota-balance) weight) err-insufficient-quota)
    (asserts! (> weight u0) err-invalid-amount)
    (map-set catch-records
      { catch-id: new-catch-id }
      {
        vessel-id: vessel-id,
        species-code: species-code,
        weight: weight,
        catch-block: stacks-block-height,
        location-zone: location-zone,
        season-id: season-id,
        verified: false,
        verifier: none
      }
    )
    (map-set quota-balances
      { vessel-id: vessel-id, species-code: species-code, season-id: season-id }
      { balance: (- (get balance quota-balance) weight) }
    )
    (map-set vessels
      { vessel-id: vessel-id }
      (merge vessel-data { total-catches: (+ (get total-catches vessel-data) u1) })
    )
    (map-set vessel-season-stats
      { vessel-id: vessel-id, season-id: season-id }
      {
        total-caught: (+ (get total-caught current-stats) weight),
        catch-count: (+ (get catch-count current-stats) u1),
        last-catch-block: stacks-block-height
      }
    )
    (var-set catch-id-nonce new-catch-id)
    (ok new-catch-id)
  )
)

;; Transfer quota between vessels
(define-public (transfer-quota
    (to-vessel-id uint)
    (species-code (string-ascii 10))
    (season-id uint)
    (amount uint)
  )
  (let
    (
      (from-vessel-lookup (unwrap! (map-get? vessel-operators { operator: tx-sender }) err-unauthorized))
      (from-vessel-id (get vessel-id from-vessel-lookup))
      (from-balance (unwrap! (map-get? quota-balances 
        { vessel-id: from-vessel-id, species-code: species-code, season-id: season-id }) err-insufficient-quota))
      (to-balance (default-to u0 (get balance (map-get? quota-balances 
        { vessel-id: to-vessel-id, species-code: species-code, season-id: season-id }))))
      (new-transfer-id (+ (var-get transfer-id-nonce) u1))
    )
    (asserts! (is-some (map-get? vessels { vessel-id: to-vessel-id })) err-vessel-not-found)
    (asserts! (is-vessel-active from-vessel-id) err-vessel-suspended)
    (asserts! (is-vessel-active to-vessel-id) err-vessel-suspended)
    (asserts! (>= (get balance from-balance) amount) err-insufficient-quota)
    (asserts! (> amount u0) err-invalid-amount)
    (map-set quota-balances
      { vessel-id: from-vessel-id, species-code: species-code, season-id: season-id }
      { balance: (- (get balance from-balance) amount) }
    )
    (map-set quota-balances
      { vessel-id: to-vessel-id, species-code: species-code, season-id: season-id }
      { balance: (+ to-balance amount) }
    )
    (map-set quota-transfers
      { transfer-id: new-transfer-id }
      {
        from-vessel: from-vessel-id,
        to-vessel: to-vessel-id,
        species-code: species-code,
        amount: amount,
        season-id: season-id,
        transfer-block: stacks-block-height
      }
    )
    (var-set transfer-id-nonce new-transfer-id)
    (ok new-transfer-id)
  )
)

;; Verify a catch report
(define-public (verify-catch (catch-id uint))
  (let
    (
      (catch-data (unwrap! (map-get? catch-records { catch-id: catch-id }) err-catch-not-found))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (not (get verified catch-data)) err-already-verified)
    (ok (map-set catch-records
      { catch-id: catch-id }
      (merge catch-data { 
        verified: true,
        verifier: (some tx-sender)
      })
    ))
  )
)

;; Close a fishing season
(define-public (close-season (season-id uint))
  (let
    (
      (season-data (unwrap! (map-get? fishing-seasons { season-id: season-id }) err-not-found))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (ok (map-set fishing-seasons
      { season-id: season-id }
      (merge season-data { is-active: false })
    ))
  )
)

;; Read-only functions

(define-read-only (get-vessel-info (vessel-id uint))
  (ok (map-get? vessels { vessel-id: vessel-id }))
)

(define-read-only (get-vessel-by-operator (operator principal))
  (match (map-get? vessel-operators { operator: operator })
    vessel-lookup (ok (map-get? vessels { vessel-id: (get vessel-id vessel-lookup) }))
    (ok none)
  )
)

(define-read-only (get-quota-balance (vessel-id uint) (species-code (string-ascii 10)) (season-id uint))
  (ok (map-get? quota-balances { vessel-id: vessel-id, species-code: species-code, season-id: season-id }))
)

(define-read-only (get-season-info (season-id uint))
  (ok (map-get? fishing-seasons { season-id: season-id }))
)

(define-read-only (get-catch-record (catch-id uint))
  (ok (map-get? catch-records { catch-id: catch-id }))
)

(define-read-only (get-species-info (species-code (string-ascii 10)))
  (ok (map-get? species-registry { species-code: species-code }))
)

(define-read-only (get-vessel-season-stats (vessel-id uint) (season-id uint))
  (ok (map-get? vessel-season-stats { vessel-id: vessel-id, season-id: season-id }))
)

(define-read-only (get-transfer-record (transfer-id uint))
  (ok (map-get? quota-transfers { transfer-id: transfer-id }))
)

(define-read-only (get-current-vessel-id-nonce)
  (ok (var-get vessel-id-nonce))
)

(define-read-only (get-current-catch-id-nonce)
  (ok (var-get catch-id-nonce))
)

(define-read-only (get-current-season-id-nonce)
  (ok (var-get season-id-nonce))
)

(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; title: fishery-quota-tracker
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

