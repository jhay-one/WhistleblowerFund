;; title: WhistleblowerFund
;; version: 1.0.0
;; summary: Multi-signature wallet for whistleblower rewards requiring agency and legal approval
;; description: This contract manages whistleblower reward funds with a multi-sig approval process.
;;              Requires both agency representative and legal counsel approval before releasing funds.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-already-approved (err u102))
(define-constant err-reward-not-found (err u103))
(define-constant err-reward-already-paid (err u104))
(define-constant err-not-enough-approvals (err u105))
(define-constant err-insufficient-funds (err u106))
(define-constant err-invalid-amount (err u107))
(define-constant err-already-signer (err u108))
(define-constant err-not-signer (err u109))

;; Data Variables
(define-data-var agency-signer principal contract-owner)
(define-data-var legal-signer principal contract-owner)
(define-data-var reward-nonce uint u0)

;; Data Maps
;; Stores reward information
(define-map rewards
  { reward-id: uint }
  {
    whistleblower: principal,
    amount: uint,
    description: (string-ascii 256),
    agency-approved: bool,
    legal-approved: bool,
    paid: bool,
    created-at: uint
  }
)

;; Stores individual approvals for each reward
(define-map approvals
  { reward-id: uint, signer: principal }
  { approved: bool }
)

;; Read-only functions

;; Get the current agency signer
(define-read-only (get-agency-signer)
  (ok (var-get agency-signer))
)

;; Get the current legal signer
(define-read-only (get-legal-signer)
  (ok (var-get legal-signer))
)

;; Get reward details
(define-read-only (get-reward (reward-id uint))
  (ok (map-get? rewards { reward-id: reward-id }))
)

;; Check if a reward is fully approved
(define-read-only (is-fully-approved (reward-id uint))
  (match (map-get? rewards { reward-id: reward-id })
    reward (ok (and (get agency-approved reward) (get legal-approved reward)))
    (err err-reward-not-found)
  )
)

;; Get contract balance
(define-read-only (get-balance)
  (ok (stx-get-balance (as-contract tx-sender)))
)

;; Check if an address has approved a specific reward
(define-read-only (has-approved (reward-id uint) (signer principal))
  (default-to false (get approved (map-get? approvals { reward-id: reward-id, signer: signer })))
)

;; Private functions

;; Check if caller is agency signer
(define-private (is-agency-signer (caller principal))
  (is-eq caller (var-get agency-signer))
)

;; Check if caller is legal signer
(define-private (is-legal-signer (caller principal))
  (is-eq caller (var-get legal-signer))
)

;; Check if caller is an authorized signer
(define-private (is-authorized-signer (caller principal))
  (or (is-agency-signer caller) (is-legal-signer caller))
)

;; Public functions

;; Update agency signer (only contract owner)
(define-public (set-agency-signer (new-signer principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (is-eq new-signer (var-get legal-signer))) err-already-signer)
    (ok (var-set agency-signer new-signer))
  )
)

;; Update legal signer (only contract owner)
(define-public (set-legal-signer (new-signer principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (is-eq new-signer (var-get agency-signer))) err-already-signer)
    (ok (var-set legal-signer new-signer))
  )
)

;; Create a new reward proposal
(define-public (propose-reward (whistleblower principal) (amount uint) (description (string-ascii 256)))
  (let
    (
      (reward-id (var-get reward-nonce))
    )
    (asserts! (is-authorized-signer tx-sender) err-not-authorized)
    (asserts! (> amount u0) err-invalid-amount)

    (map-set rewards
      { reward-id: reward-id }
      {
        whistleblower: whistleblower,
        amount: amount,
        description: description,
        agency-approved: false,
        legal-approved: false,
        paid: false,
        created-at: block-height
      }
    )

    (var-set reward-nonce (+ reward-id u1))
    (ok reward-id)
  )
)

;; Approve a reward (agency or legal)
(define-public (approve-reward (reward-id uint))
  (let
    (
      (reward (unwrap! (map-get? rewards { reward-id: reward-id }) err-reward-not-found))
      (is-agency (is-agency-signer tx-sender))
      (is-legal (is-legal-signer tx-sender))
    )
    (asserts! (is-authorized-signer tx-sender) err-not-authorized)
    (asserts! (not (get paid reward)) err-reward-already-paid)
    (asserts! (not (has-approved reward-id tx-sender)) err-already-approved)

    ;; Record the approval
    (map-set approvals
      { reward-id: reward-id, signer: tx-sender }
      { approved: true }
    )

    ;; Update the reward status
    (map-set rewards
      { reward-id: reward-id }
      (merge reward {
        agency-approved: (or (get agency-approved reward) is-agency),
        legal-approved: (or (get legal-approved reward) is-legal)
      })
    )

    (ok true)
  )
)

;; Release funds to whistleblower (requires both approvals)
(define-public (release-reward (reward-id uint))
  (let
    (
      (reward (unwrap! (map-get? rewards { reward-id: reward-id }) err-reward-not-found))
      (amount (get amount reward))
      (whistleblower (get whistleblower reward))
    )
    (asserts! (is-authorized-signer tx-sender) err-not-authorized)
    (asserts! (not (get paid reward)) err-reward-already-paid)
    (asserts! (get agency-approved reward) err-not-enough-approvals)
    (asserts! (get legal-approved reward) err-not-enough-approvals)
    (asserts! (>= (stx-get-balance (as-contract tx-sender)) amount) err-insufficient-funds)

    ;; Transfer funds to whistleblower
    (try! (as-contract (stx-transfer? amount tx-sender whistleblower)))

    ;; Mark as paid
    (map-set rewards
      { reward-id: reward-id }
      (merge reward { paid: true })
    )

    (ok true)
  )
)

;; Deposit funds into the contract (anyone can deposit)
(define-public (deposit (amount uint))
  (begin
    (asserts! (> amount u0) err-invalid-amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (ok true)
  )
)
