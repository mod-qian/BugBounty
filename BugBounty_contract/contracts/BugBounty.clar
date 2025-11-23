;; title: BugBounty
;; version: 1.0.0
;; summary: ERC-20 token for rewarding whitehat hacker contributions
;; description: Issues fungible tokens based on security disclosures, tracking on-chain impact

;; traits
;; Define SIP-010 trait locally for development
(define-trait sip-010-trait
  (
    (transfer (uint principal principal (optional (buff 34))) (response bool uint))
    (get-name () (response (string-ascii 32) uint))
    (get-symbol () (response (string-ascii 10) uint))
    (get-decimals () (response uint uint))
    (get-balance (principal) (response uint uint))
    (get-total-supply () (response uint uint))
    (get-token-uri () (response (optional (string-utf8 256)) uint))
  )
)

;; token definitions
(define-fungible-token bug-bounty-token)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-disclosure-not-found (err u103))
(define-constant err-already-rewarded (err u104))
(define-constant err-invalid-severity (err u105))
(define-constant err-disclosure-exists (err u106))

;; Severity levels and their base rewards
(define-constant severity-low u1)
(define-constant severity-medium u2)
(define-constant severity-high u3)
(define-constant severity-critical u4)

(define-constant reward-low u100)
(define-constant reward-medium u500)
(define-constant reward-high u2000)
(define-constant reward-critical u10000)

;; data vars
(define-data-var total-disclosures uint u0)
(define-data-var total-rewards-issued uint u0)
(define-data-var token-name (string-ascii 32) "BugBounty Token")
(define-data-var token-symbol (string-ascii 10) "BBT")
(define-data-var token-uri (optional (string-utf8 256)) none)
(define-data-var token-decimals uint u6)

;; data maps
;; Track authorized reviewers who can approve disclosures
(define-map authorized-reviewers principal bool)

;; Store disclosure information
(define-map disclosures
  uint
  {
    reporter: principal,
    severity: uint,
    description-hash: (buff 32),
    timestamp: uint,
    rewarded: bool,
    reward-amount: uint,
    impact-score: uint
  }
)

;; Track disclosures by reporter
(define-map reporter-disclosures principal (list 100 uint))

;; Track total rewards per reporter
(define-map reporter-total-rewards principal uint)

;; public functions

;; SIP-010 Transfer function
(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
  (begin
    (asserts! (is-eq tx-sender sender) err-not-authorized)
    (asserts! (> amount u0) err-invalid-amount)
    (try! (ft-transfer? bug-bounty-token amount sender recipient))
    (match memo to-print (print to-print) 0x)
    (ok true)
  )
)

;; Add an authorized reviewer
(define-public (add-reviewer (reviewer principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-reviewers reviewer true))
  )
)

;; Remove an authorized reviewer
(define-public (remove-reviewer (reviewer principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-delete authorized-reviewers reviewer))
  )
)

;; Submit a new security disclosure
(define-public (submit-disclosure (severity uint) (description-hash (buff 32)) (impact-score uint))
  (let
    (
      (disclosure-id (var-get total-disclosures))
      (reporter tx-sender)
      (current-disclosures (default-to (list) (map-get? reporter-disclosures reporter)))
    )
    ;; Validate severity level
    (asserts! (and (>= severity severity-low) (<= severity severity-critical)) err-invalid-severity)

    ;; Store the disclosure
    (map-set disclosures disclosure-id {
      reporter: reporter,
      severity: severity,
      description-hash: description-hash,
      timestamp: stacks-block-height,
      rewarded: false,
      reward-amount: u0,
      impact-score: impact-score
    })

    ;; Update reporter's disclosure list
    (map-set reporter-disclosures reporter (unwrap! (as-max-len? (append current-disclosures disclosure-id) u100) err-invalid-amount))

    ;; Increment total disclosures
    (var-set total-disclosures (+ disclosure-id u1))

    (print {event: "disclosure-submitted", disclosure-id: disclosure-id, reporter: reporter, severity: severity})
    (ok disclosure-id)
  )
)

;; Approve and reward a disclosure (only authorized reviewers)
(define-public (approve-disclosure (disclosure-id uint) (reward-multiplier uint))
  (let
    (
      (disclosure (unwrap! (map-get? disclosures disclosure-id) err-disclosure-not-found))
      (reporter (get reporter disclosure))
      (severity (get severity disclosure))
      (impact-score (get impact-score disclosure))
      (base-reward (get-base-reward severity))
      (final-reward (calculate-reward base-reward impact-score reward-multiplier))
      (current-reporter-rewards (default-to u0 (map-get? reporter-total-rewards reporter)))
    )
    ;; Check authorization
    (asserts! (or (is-eq tx-sender contract-owner) (default-to false (map-get? authorized-reviewers tx-sender))) err-not-authorized)

    ;; Check not already rewarded
    (asserts! (not (get rewarded disclosure)) err-already-rewarded)

    ;; Mint tokens to reporter
    (try! (ft-mint? bug-bounty-token final-reward reporter))

    ;; Update disclosure as rewarded
    (map-set disclosures disclosure-id (merge disclosure {
      rewarded: true,
      reward-amount: final-reward
    }))

    ;; Update reporter's total rewards
    (map-set reporter-total-rewards reporter (+ current-reporter-rewards final-reward))

    ;; Update total rewards issued
    (var-set total-rewards-issued (+ (var-get total-rewards-issued) final-reward))

    (print {event: "disclosure-approved", disclosure-id: disclosure-id, reporter: reporter, reward: final-reward})
    (ok final-reward)
  )
)

;; Owner can mint additional tokens for special rewards
(define-public (mint-bonus (amount uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    (try! (ft-mint? bug-bounty-token amount recipient))
    (var-set total-rewards-issued (+ (var-get total-rewards-issued) amount))
    (print {event: "bonus-minted", recipient: recipient, amount: amount})
    (ok true)
  )
)

;; Set token URI
(define-public (set-token-uri (new-uri (optional (string-utf8 256))))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set token-uri new-uri))
  )
)

;; read only functions

;; SIP-010 get-name
(define-read-only (get-name)
  (ok (var-get token-name))
)

;; SIP-010 get-symbol
(define-read-only (get-symbol)
  (ok (var-get token-symbol))
)

;; SIP-010 get-decimals
(define-read-only (get-decimals)
  (ok (var-get token-decimals))
)

;; SIP-010 get-balance
(define-read-only (get-balance (who principal))
  (ok (ft-get-balance bug-bounty-token who))
)

;; SIP-010 get-total-supply
(define-read-only (get-total-supply)
  (ok (ft-get-supply bug-bounty-token))
)

;; SIP-010 get-token-uri
(define-read-only (get-token-uri)
  (ok (var-get token-uri))
)

;; Get disclosure details
(define-read-only (get-disclosure (disclosure-id uint))
  (map-get? disclosures disclosure-id)
)

;; Get total number of disclosures
(define-read-only (get-total-disclosures)
  (var-get total-disclosures)
)

;; Get total rewards issued
(define-read-only (get-total-rewards-issued)
  (var-get total-rewards-issued)
)

;; Check if principal is authorized reviewer
(define-read-only (is-authorized-reviewer (who principal))
  (default-to false (map-get? authorized-reviewers who))
)

;; Get reporter's disclosure IDs
(define-read-only (get-reporter-disclosures (reporter principal))
  (default-to (list) (map-get? reporter-disclosures reporter))
)

;; Get reporter's total rewards
(define-read-only (get-reporter-total-rewards (reporter principal))
  (default-to u0 (map-get? reporter-total-rewards reporter))
)

;; Get base reward for severity level
(define-read-only (get-base-reward (severity uint))
  (if (is-eq severity severity-critical)
    reward-critical
    (if (is-eq severity severity-high)
      reward-high
      (if (is-eq severity severity-medium)
        reward-medium
        reward-low
      )
    )
  )
)

;; private functions

;; Calculate final reward based on base reward, impact score, and multiplier
(define-private (calculate-reward (base-reward uint) (impact-score uint) (multiplier uint))
  (let
    (
      ;; Impact score ranges from 1-100, normalize to percentage
      (impact-factor (+ u100 impact-score))
      ;; Multiplier is in percentage (100 = 1x, 200 = 2x)
      (adjusted-multiplier (if (> multiplier u0) multiplier u100))
    )
    ;; Final reward = base * impact-factor * multiplier / 10000
    (/ (* (* base-reward impact-factor) adjusted-multiplier) u10000)
  )
)
