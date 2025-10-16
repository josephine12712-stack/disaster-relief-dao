;; Disaster Relief DAO - Governance Contract
;; Manages DAO governance, proposals, voting, and member management for crisis response

;; ===========================================
;; CONSTANTS
;; ===========================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u601))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u602))
(define-constant ERR-INVALID-PROPOSAL (err u603))
(define-constant ERR-ALREADY-VOTED (err u604))
(define-constant ERR-VOTING-CLOSED (err u605))
(define-constant ERR-NOT-MEMBER (err u606))
(define-constant ERR-ALREADY-MEMBER (err u607))
(define-constant ERR-INSUFFICIENT-FUNDS (err u608))
(define-constant ERR-PROPOSAL-NOT-APPROVED (err u609))
(define-constant ERR-PROPOSAL-ALREADY-EXECUTED (err u610))
(define-constant ERR-INVALID-AMOUNT (err u611))
(define-constant ERR-INVALID-URGENCY (err u612))

;; Proposal statuses
(define-constant STATUS-PENDING "pending")
(define-constant STATUS-ACTIVE "active")
(define-constant STATUS-APPROVED "approved")
(define-constant STATUS-REJECTED "rejected")
(define-constant STATUS-EXECUTED "executed")
(define-constant STATUS-EXPIRED "expired")

;; Proposal types and urgency levels
(define-constant EMERGENCY-PROPOSAL u5)
(define-constant HIGH-URGENCY u4)
(define-constant MEDIUM-URGENCY u3)
(define-constant LOW-URGENCY u2)
(define-constant PLANNING-URGENCY u1)

;; Voting periods (in blocks)
(define-constant EMERGENCY-VOTING-PERIOD u144)    ;; ~1 day
(define-constant STANDARD-VOTING-PERIOD u1008)    ;; ~7 days
(define-constant GOVERNANCE-VOTING-PERIOD u2016)  ;; ~14 days

;; Voting thresholds (percentage * 100)
(define-constant EMERGENCY-THRESHOLD u6000)  ;; 60%
(define-constant STANDARD-THRESHOLD u5000)   ;; 50%
(define-constant GOVERNANCE-THRESHOLD u7500) ;; 75%

;; System limits
(define-constant MAX-PROPOSAL-AMOUNT u10000000)  ;; 10M micro-STX
(define-constant MIN-PROPOSAL-AMOUNT u10000)     ;; 10 STX
(define-constant MAX-MEMBERS u1000)
(define-constant INITIAL-VOTING-POWER u100)

;; ===========================================
;; DATA VARIABLES
;; ===========================================

;; DAO administrator
(define-data-var dao-admin principal tx-sender)

;; Proposal counter
(define-data-var next-proposal-id uint u1)

;; Total DAO members
(define-data-var total-members uint u0)

;; Total voting power in DAO
(define-data-var total-voting-power uint u0)

;; Emergency mode flag
(define-data-var emergency-mode bool false)

;; ===========================================
;; DATA MAPS
;; ===========================================

;; Proposal registry
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        requested-amount: uint,
        disaster-type: (string-ascii 50),
        affected-area: (string-ascii 100),
        urgency-level: uint,
        votes-for: uint,
        votes-against: uint,
        total-voters: uint,
        status: (string-ascii 20),
        created-at: uint,
        deadline: uint,
        executed-at: (optional uint)
    }
)

;; DAO member registry
(define-map dao-members
    principal
    {
        join-date: uint,
        voting-power: uint,
        proposals-created: uint,
        votes-cast: uint,
        reputation-score: uint,
        is-active: bool,
        member-type: (string-ascii 30)
    }
)

;; Voting records - track individual votes
(define-map votes
    {proposal-id: uint, voter: principal}
    {
        vote: bool,  ;; true = for, false = against
        voting-power-used: uint,
        timestamp: uint
    }
)

;; Member proposals - track proposals by member
(define-map member-proposals
    principal
    (list 50 uint)
)

;; ===========================================
;; PUBLIC FUNCTIONS
;; ===========================================

;; Add new member to DAO
(define-public (add-member (new-member principal) (member-type (string-ascii 30)))
    (let
        (
            (caller tx-sender)
            (current-members (var-get total-members))
        )
        ;; Verify caller is admin or existing member with high reputation
        (asserts! (or 
            (is-eq caller (var-get dao-admin))
            (and 
                (is-some (map-get? dao-members caller))
                (>= (default-to u0 (get reputation-score (map-get? dao-members caller))) u500)
            )
        ) ERR-NOT-AUTHORIZED)
        
        ;; Check if already a member
        (asserts! (is-none (map-get? dao-members new-member)) ERR-ALREADY-MEMBER)
        (asserts! (< current-members MAX-MEMBERS) (err u613))
        
        ;; Add member
        (map-set dao-members new-member
            {
                join-date: burn-block-height,
                voting-power: INITIAL-VOTING-POWER,
                proposals-created: u0,
                votes-cast: u0,
                reputation-score: u100,
                is-active: true,
                member-type: member-type
            }
        )
        
        ;; Update totals
        (var-set total-members (+ current-members u1))
        (var-set total-voting-power (+ (var-get total-voting-power) INITIAL-VOTING-POWER))
        
        (ok true)
    )
)

;; Create disaster relief proposal
(define-public (create-proposal 
    (title (string-ascii 100)) 
    (description (string-ascii 500)) 
    (requested-amount uint) 
    (disaster-type (string-ascii 50)) 
    (affected-area (string-ascii 100)) 
    (urgency-level uint))
    (let
        (
            (caller tx-sender)
            (proposal-id (var-get next-proposal-id))
            (member-data (unwrap! (map-get? dao-members caller) ERR-NOT-MEMBER))
            (voting-period (get-voting-period urgency-level))
        )
        ;; Validate inputs
        (asserts! (get is-active member-data) ERR-NOT-AUTHORIZED)
        (asserts! (and (>= requested-amount MIN-PROPOSAL-AMOUNT) (<= requested-amount MAX-PROPOSAL-AMOUNT)) ERR-INVALID-AMOUNT)
        (asserts! (and (>= urgency-level u1) (<= urgency-level u5)) ERR-INVALID-URGENCY)
        (asserts! (> (len title) u0) ERR-INVALID-PROPOSAL)
        (asserts! (> (len description) u0) ERR-INVALID-PROPOSAL)
        
        ;; Create proposal
        (map-set proposals proposal-id
            {
                proposer: caller,
                title: title,
                description: description,
                requested-amount: requested-amount,
                disaster-type: disaster-type,
                affected-area: affected-area,
                urgency-level: urgency-level,
                votes-for: u0,
                votes-against: u0,
                total-voters: u0,
                status: STATUS-ACTIVE,
                created-at: burn-block-height,
                deadline: (+ burn-block-height voting-period),
                executed-at: none
            }
        )
        
        ;; Update member's proposal list
        (map-set member-proposals caller
            (unwrap! (as-max-len? 
                (append (default-to (list) (map-get? member-proposals caller)) proposal-id) 
                u50) (err u614))
        )
        
        ;; Update member stats
        (map-set dao-members caller
            (merge member-data {
                proposals-created: (+ (get proposals-created member-data) u1),
                reputation-score: (+ (get reputation-score member-data) u50)
            })
        )
        
        ;; Update proposal counter
        (var-set next-proposal-id (+ proposal-id u1))
        
        (ok proposal-id)
    )
)

;; Vote on proposal
(define-public (vote-on-proposal (proposal-id uint) (vote bool))
    (let
        (
            (caller tx-sender)
            (proposal-data (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (member-data (unwrap! (map-get? dao-members caller) ERR-NOT-MEMBER))
            (voting-power (get voting-power member-data))
            (vote-key {proposal-id: proposal-id, voter: caller})
        )
        ;; Validate voting eligibility
        (asserts! (get is-active member-data) ERR-NOT-AUTHORIZED)
        (asserts! (is-none (map-get? votes vote-key)) ERR-ALREADY-VOTED)
        (asserts! (<= burn-block-height (get deadline proposal-data)) ERR-VOTING-CLOSED)
        (asserts! (is-eq (get status proposal-data) STATUS-ACTIVE) ERR-VOTING-CLOSED)
        
        ;; Record vote
        (map-set votes vote-key
            {
                vote: vote,
                voting-power-used: voting-power,
                timestamp: burn-block-height
            }
        )
        
        ;; Update proposal vote counts
        (map-set proposals proposal-id
            (merge proposal-data {
                votes-for: (if vote 
                    (+ (get votes-for proposal-data) voting-power)
                    (get votes-for proposal-data)
                ),
                votes-against: (if vote 
                    (get votes-against proposal-data)
                    (+ (get votes-against proposal-data) voting-power)
                ),
                total-voters: (+ (get total-voters proposal-data) u1)
            })
        )
        
        ;; Update member stats
        (map-set dao-members caller
            (merge member-data {
                votes-cast: (+ (get votes-cast member-data) u1),
                reputation-score: (+ (get reputation-score member-data) u10)
            })
        )
        
        (ok true)
    )
)

;; Execute approved proposal
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (caller tx-sender)
            (proposal-data (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (total-votes (+ (get votes-for proposal-data) (get votes-against proposal-data)))
            (approval-threshold (get-approval-threshold (get urgency-level proposal-data)))
            (approval-rate (if (> total-votes u0) 
                (/ (* (get votes-for proposal-data) u10000) total-votes) 
                u0))
        )
        ;; Validate execution conditions
        (asserts! (or 
            (is-eq caller (var-get dao-admin))
            (is-eq caller (get proposer proposal-data))
        ) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status proposal-data) STATUS-ACTIVE) ERR-PROPOSAL-ALREADY-EXECUTED)
        (asserts! (> burn-block-height (get deadline proposal-data)) ERR-VOTING-CLOSED)
        (asserts! (>= approval-rate approval-threshold) ERR-PROPOSAL-NOT-APPROVED)
        
        ;; Mark proposal as executed
        (map-set proposals proposal-id
            (merge proposal-data {
                status: STATUS-EXECUTED,
                executed-at: (some burn-block-height)
            })
        )
        
        ;; Update proposer reputation
        (let ((proposer-data (unwrap! (map-get? dao-members (get proposer proposal-data)) ERR-NOT-MEMBER)))
            (map-set dao-members (get proposer proposal-data)
                (merge proposer-data {
                    reputation-score: (+ (get reputation-score proposer-data) u200)
                })
            )
        )
        
        (ok (get requested-amount proposal-data))
    )
)

;; Update member status (activate/deactivate)
(define-public (update-member-status (member principal) (active bool))
    (let
        (
            (caller tx-sender)
            (member-data (unwrap! (map-get? dao-members member) ERR-NOT-MEMBER))
        )
        ;; Only admin can update member status
        (asserts! (is-eq caller (var-get dao-admin)) ERR-NOT-AUTHORIZED)
        
        ;; Update member status
        (map-set dao-members member
            (merge member-data {is-active: active})
        )
        
        (ok true)
    )
)

;; Toggle emergency mode
(define-public (toggle-emergency-mode)
    (let
        (
            (caller tx-sender)
            (current-mode (var-get emergency-mode))
        )
        ;; Only admin can toggle emergency mode
        (asserts! (is-eq caller (var-get dao-admin)) ERR-NOT-AUTHORIZED)
        
        (var-set emergency-mode (not current-mode))
        (ok (not current-mode))
    )
)

;; ===========================================
;; READ-ONLY FUNCTIONS
;; ===========================================

;; Get proposal information
(define-read-only (get-proposal-info (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get member information
(define-read-only (get-member-info (member principal))
    (map-get? dao-members member)
)

;; Get vote record
(define-read-only (get-vote-record (proposal-id uint) (voter principal))
    (map-get? votes {proposal-id: proposal-id, voter: voter})
)

;; Get member's proposals
(define-read-only (get-member-proposals (member principal))
    (default-to (list) (map-get? member-proposals member))
)

;; Get total DAO statistics
(define-read-only (get-dao-stats)
    {
        total-members: (var-get total-members),
        total-voting-power: (var-get total-voting-power),
        next-proposal-id: (var-get next-proposal-id),
        emergency-mode: (var-get emergency-mode)
    }
)

;; Check if address is member
(define-read-only (is-dao-member (address principal))
    (is-some (map-get? dao-members address))
)

;; Get proposal status with voting results
(define-read-only (get-proposal-status (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal-data
        (let 
            (
                (total-votes (+ (get votes-for proposal-data) (get votes-against proposal-data)))
                (approval-rate (if (> total-votes u0) 
                    (/ (* (get votes-for proposal-data) u10000) total-votes) 
                    u0))
            )
            (some {
                status: (get status proposal-data),
                votes-for: (get votes-for proposal-data),
                votes-against: (get votes-against proposal-data),
                total-voters: (get total-voters proposal-data),
                approval-rate: approval-rate,
                is-approved: (>= approval-rate (get-approval-threshold (get urgency-level proposal-data)))
            })
        )
        none
    )
)

;; ===========================================
;; PRIVATE FUNCTIONS
;; ===========================================

;; Get voting period based on urgency
(define-private (get-voting-period (urgency uint))
    (if (is-eq urgency EMERGENCY-PROPOSAL)
        EMERGENCY-VOTING-PERIOD
        (if (>= urgency HIGH-URGENCY)
            STANDARD-VOTING-PERIOD
            GOVERNANCE-VOTING-PERIOD
        )
    )
)

;; Get approval threshold based on urgency
(define-private (get-approval-threshold (urgency uint))
    (if (is-eq urgency EMERGENCY-PROPOSAL)
        EMERGENCY-THRESHOLD
        (if (>= urgency HIGH-URGENCY)
            STANDARD-THRESHOLD
            GOVERNANCE-THRESHOLD
        )
    )
)

