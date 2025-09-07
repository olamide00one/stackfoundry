;; ------------------------------------------------------------
;; StackFoundry
;; DAO-powered Milestone Crowdfunding + Backer Rewards + Subscriptions
;; Clarity v2 contract (single-file, modular sections, with guards)
;; ------------------------------------------------------------
;; DISCLAIMER: This contract is designed to be a comprehensive, production-style
;; reference. You should still audit, lint, and test with Clarinet before mainnet.
;; ------------------------------------------------------------

(define-constant ERR-NOT-AUTH       (err u100))
(define-constant ERR-NOT-FOUND      (err u101))
(define-constant ERR-BAD-STATE      (err u102))
(define-constant ERR-BAD-INPUT      (err u103))
(define-constant ERR-INSUFFICIENT   (err u104))
(define-constant ERR-ALREADY        (err u105))
(define-constant ERR-NO-DUE         (err u106))
(define-constant ERR-NO-VOTE        (err u107))
(define-constant ERR-OVERFUND       (err u108))
(define-constant ERR-NO-FUNDS       (err u109))
(define-constant ERR-NO-REWARD      (err u110))

(define-data-var contract-owner principal tx-sender)

;; DAO Admin set - simple governance placeholder. Can be replaced by a real DAO later.
(define-map dao-admins { who: principal } { active: bool })

;; Global parameters (can be tuned by DAO admins)
(define-data-var fee-bps                 uint u300)       ;; 3% fee
(define-data-var backer-reward-bps       uint u1500)      ;; 15% of fee goes back to backers as rewards
(define-data-var quorum-bps              uint u2000)      ;; 20% of unique funders must vote
(define-data-var approve-threshold-bps   uint u6000)      ;; 60% of votes must approve
(define-data-var min-milestone-amount    uint u1000000)   ;; min 0.01 STX
(define-data-var max-milestones          uint u100)       ;; sanity cap
(define-data-var treasury                principal tx-sender) ;; fee sink (can be a multisig or DAO vault)

;; Project + milestone model ----------------------------------------------------
(define-data-var next-project-id uint u1)

(define-map projects
  { id: uint }
  {
    creator: principal,
    title: (string-utf8 64),
    goal: uint,
    raised: uint,
    milestones: uint,
    active: bool,
    success: bool,
    reputation: uint
  }
)

(define-map milestones
  { project-id: uint, index: uint }
  {
    amount: uint,
    deadline: uint,              ;; block-height deadline for submission
    collected: uint,             ;; STX collected for this milestone
    submitted: bool,
    approved: bool,
    released: bool,
    evidence-hash: (optional (buff 32)),
    votes-yes: uint,
    votes-no: uint,
    unique-voters: uint
  }
)

;; Track contributions per backer per milestone
(define-map contributions
  { project-id: uint, index: uint, backer: principal }
  {
    amount: uint,
    contributed-at: uint
  }
)

;; Track rewards owed to each backer after milestone finalize
(define-map rewards
  { project-id: uint, index: uint, backer: principal }
  {
    amount: uint
  }
)

;; Track votes (one per backer) on a milestone
(define-map votes
  { project-id: uint, index: uint, voter: principal }
  {
    decision: bool
  }
)

;; Subscriptions (pull-based: subscriber calls pay-subscription with STX)
(define-map subscriptions
  { project-id: uint, subscriber: principal }
  {
    amount: uint,              ;; per period payment amount
    period: uint,              ;; in blocks
    next-charge: uint,         ;; block height due
    active: bool
  }
)

;; Utilities -------------------------------------------------------------------
(define-read-only (is-admin (who principal))
  (or (is-eq who (var-get contract-owner))
      (default-to false (get active (map-get? dao-admins { who: who }))))
)

(define-private (expect (ok? (response bool uint)))
  (match ok?
    success (ok true)
    error (err error))
)

(define-private (u-percent (amount uint) (bps uint))
  (as-max-int (mul-div amount bps u10000))
)

(define-private (mul-div (a uint) (b uint) (c uint))
  (as-max-int (/ (* a b) c))
)

(define-private (as-max-int (x uint)) x) ;; clarity uints are safe; helper for readability

(define-read-only (get-project (project-id uint)) (map-get? projects { id: project-id }))
(define-read-only (get-milestone (project-id uint) (index uint)) (map-get? milestones { project-id: project-id, index: index }))
(define-read-only (get-contribution (project-id uint) (index uint) (who principal)) (map-get? contributions { project-id: project-id, index: index, backer: who }))
(define-read-only (get-reward (project-id uint) (index uint) (who principal)) (map-get? rewards { project-id: project-id, index: index, backer: who }))

;; Admin / DAO controls ---------------------------------------------------------
(define-public (add-admin (who principal))
  (let
    ((new-admin-data { who: who }))
    (begin
      (asserts! (is-admin tx-sender) ERR-NOT-AUTH)
      (ok (map-set dao-admins new-admin-data { active: true }))
    )
  )
)

(define-public (remove-admin (who principal))
  (let
    ((admin-data { who: who }))
    (begin
      (asserts! (is-admin tx-sender) ERR-NOT-AUTH)
      (ok (map-set dao-admins admin-data { active: false }))
    )
  )
)

(define-public (set-params (fee uint) (backer-bps uint))
  (begin
    (asserts! (is-admin tx-sender) ERR-NOT-AUTH)
    (asserts! (< fee u10000) ERR-BAD-INPUT)  ;; ensure fee is less than 100%
    (asserts! (< backer-bps u10000) ERR-BAD-INPUT)  ;; ensure backer reward is less than 100%
    (ok (begin 
      (var-set fee-bps fee)
      (var-set backer-reward-bps backer-bps)
      true))
  )
)