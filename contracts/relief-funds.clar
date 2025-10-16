;; Disaster Relief DAO - Relief Funds Contract
;; Manages donations, fund allocation, and beneficiary tracking for disaster relief efforts

;; ===========================================
;; CONSTANTS
;; ===========================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u701))
(define-constant ERR-INSUFFICIENT-FUNDS (err u702))
(define-constant ERR-INVALID-AMOUNT (err u703))
(define-constant ERR-BENEFICIARY-NOT-FOUND (err u704))
(define-constant ERR-ALREADY-REGISTERED (err u705))
(define-constant ERR-INVALID-BENEFICIARY (err u706))
(define-constant ERR-ALLOCATION-FAILED (err u707))
(define-constant ERR-FUNDS-LOCKED (err u708))
(define-constant ERR-INVALID-DONATION (err u709))
(define-constant ERR-EMERGENCY-ONLY (err u710))

;; Beneficiary statuses
(define-constant STATUS-REGISTERED "registered")
(define-constant STATUS-VERIFIED "verified")
(define-constant STATUS-ALLOCATED "allocated")
(define-constant STATUS-DISBURSED "disbursed")
(define-constant STATUS-COMPLETED "completed")

;; Donor types
(define-constant DONOR-INDIVIDUAL "individual")
(define-constant DONOR-ORGANIZATION "organization")
(define-constant DONOR-GOVERNMENT "government")
(define-constant DONOR-ANONYMOUS "anonymous")

;; Fund allocation limits
(define-constant MIN-DONATION u1000)           ;; 0.001 STX minimum
(define-constant MAX-INDIVIDUAL-ALLOCATION u500000)  ;; 0.5 STX per individual
(define-constant EMERGENCY-RESERVE-RATIO u2000)      ;; 20% reserve for emergencies
(define-constant ADMIN-FEE_RATIO u500)               ;; 5% admin fee

;; System limits
(define-constant MAX-BENEFICIARIES u10000)
(define-constant MAX-FAMILY-SIZE u20)
(define-constant MAX-DONATIONS-PER-BLOCK u100)

;; ===========================================
;; DATA VARIABLES
;; ===========================================

;; Fund administrators
(define-data-var fund-admin principal tx-sender)

;; Total fund balance
(define-data-var total-balance uint u0)

;; Total donations received
(define-data-var total-donations-received uint u0)

;; Total funds allocated
(define-data-var total-allocated uint u0)

;; Total funds disbursed
(define-data-var total-disbursed uint u0)

;; Emergency reserve amount
(define-data-var emergency-reserve uint u0)

;; Next beneficiary ID
(define-data-var next-beneficiary-id uint u1)

;; Next donation ID
(define-data-var next-donation-id uint u1)

;; Fund operations enabled
(define-data-var operations-enabled bool true)

;; ===========================================
;; DATA MAPS
;; ===========================================

;; Beneficiary registry
(define-map beneficiaries
    uint
    {
        address: principal,
        location: (string-ascii 100),
        disaster-type: (string-ascii 50),
        family-size: uint,
        urgent-needs: (string-ascii 200),
        allocated-amount: uint,
        disbursed-amount: uint,
        registration-date: uint,
        verification-date: (optional uint),
        status: (string-ascii 20),
        verified-by: (optional principal)
    }
)

;; Donation records
(define-map donations
    uint
    {
        donor: principal,
        amount: uint,
        donation-date: uint,
        disaster-reference: (optional uint),
        donor-type: (string-ascii 30),
        message: (optional (string-ascii 200))
    }
)

;; Allocation records
(define-map allocations
    uint
    {
        beneficiary-id: uint,
        amount: uint,
        allocated-by: principal,
        allocation-date: uint,
        proposal-reference: (optional uint),
        disbursement-date: (optional uint),
        status: (string-ascii 20)
    }
)

;; Beneficiary address mapping
(define-map address-to-beneficiary
    principal
    uint
)

;; Donor statistics
(define-map donor-stats
    principal
    {
        total-donated: uint,
        donation-count: uint,
        first-donation: uint,
        last-donation: uint,
        donor-type: (string-ascii 30)
    }
)

;; Daily donation tracking
(define-map daily-donations
    uint  ;; block height
    {
        total-amount: uint,
        donation-count: uint,
        unique-donors: uint
    }
)

;; ===========================================
;; PUBLIC FUNCTIONS
;; ===========================================

;; Donate funds to relief pool
(define-public (donate-funds (amount uint) (donor-type (string-ascii 30)) (message (optional (string-ascii 200))))
    (let
        (
            (caller tx-sender)
            (donation-id (var-get next-donation-id))
            (current-balance (var-get total-balance))
            (current-donations (var-get total-donations-received))
            (today-donations (default-to {total-amount: u0, donation-count: u0, unique-donors: u0} 
                            (map-get? daily-donations burn-block-height)))
        )
        ;; Validate donation
        (asserts! (var-get operations-enabled) ERR-FUNDS-LOCKED)
        (asserts! (>= amount MIN-DONATION) ERR-INVALID-AMOUNT)
        (asserts! (< (get donation-count today-donations) MAX-DONATIONS-PER-BLOCK) (err u711))
        
        ;; Process STX transfer (simulated - in real implementation would use stx-transfer?)
        ;; (unwrap! (stx-transfer? amount caller (as-contract tx-sender)) ERR-INSUFFICIENT-FUNDS)
        
        ;; Record donation
        (map-set donations donation-id
            {
                donor: caller,
                amount: amount,
                donation-date: burn-block-height,
                disaster-reference: none,
                donor-type: donor-type,
                message: message
            }
        )
        
        ;; Update donor statistics
        (map-set donor-stats caller
            (merge (default-to
                {
                    total-donated: u0,
                    donation-count: u0,
                    first-donation: burn-block-height,
                    last-donation: u0,
                    donor-type: donor-type
                }
                (map-get? donor-stats caller)
            ) {
                total-donated: (+ 
                    (default-to u0 (get total-donated (map-get? donor-stats caller)))
                    amount
                ),
                donation-count: (+ 
                    (default-to u0 (get donation-count (map-get? donor-stats caller)))
                    u1
                ),
                last-donation: burn-block-height
            })
        )
        
        ;; Update daily tracking
        (map-set daily-donations burn-block-height
            {
                total-amount: (+ (get total-amount today-donations) amount),
                donation-count: (+ (get donation-count today-donations) u1),
                unique-donors: (if (is-none (map-get? donor-stats caller))
                    (+ (get unique-donors today-donations) u1)
                    (get unique-donors today-donations)
                )
            }
        )
        
        ;; Update global totals
        (var-set total-balance (+ current-balance amount))
        (var-set total-donations-received (+ current-donations amount))
        (var-set next-donation-id (+ donation-id u1))
        
        ;; Update emergency reserve (20% of donations)
        (var-set emergency-reserve 
            (+ (var-get emergency-reserve) (/ (* amount EMERGENCY-RESERVE-RATIO) u10000))
        )
        
        (ok donation-id)
    )
)

;; Register disaster victim as beneficiary
(define-public (register-beneficiary 
    (victim-address principal) 
    (location (string-ascii 100)) 
    (disaster-type (string-ascii 50)) 
    (family-size uint) 
    (urgent-needs (string-ascii 200)))
    (let
        (
            (caller tx-sender)
            (beneficiary-id (var-get next-beneficiary-id))
        )
        ;; Validate registration
        (asserts! (var-get operations-enabled) ERR-FUNDS-LOCKED)
        (asserts! (is-none (map-get? address-to-beneficiary victim-address)) ERR-ALREADY-REGISTERED)
        (asserts! (<= family-size MAX-FAMILY-SIZE) ERR-INVALID-BENEFICIARY)
        (asserts! (> (len location) u0) ERR-INVALID-BENEFICIARY)
        (asserts! (> (len disaster-type) u0) ERR-INVALID-BENEFICIARY)
        (asserts! (< beneficiary-id MAX-BENEFICIARIES) (err u712))
        
        ;; Register beneficiary
        (map-set beneficiaries beneficiary-id
            {
                address: victim-address,
                location: location,
                disaster-type: disaster-type,
                family-size: family-size,
                urgent-needs: urgent-needs,
                allocated-amount: u0,
                disbursed-amount: u0,
                registration-date: burn-block-height,
                verification-date: none,
                status: STATUS-REGISTERED,
                verified-by: none
            }
        )
        
        ;; Map address to beneficiary ID
        (map-set address-to-beneficiary victim-address beneficiary-id)
        
        ;; Update counter
        (var-set next-beneficiary-id (+ beneficiary-id u1))
        
        (ok beneficiary-id)
    )
)

;; Verify beneficiary (admin function)
(define-public (verify-beneficiary (beneficiary-id uint))
    (let
        (
            (caller tx-sender)
            (beneficiary-data (unwrap! (map-get? beneficiaries beneficiary-id) ERR-BENEFICIARY-NOT-FOUND))
        )
        ;; Only admin can verify
        (asserts! (is-eq caller (var-get fund-admin)) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status beneficiary-data) STATUS-REGISTERED) ERR-INVALID-BENEFICIARY)
        
        ;; Update beneficiary status
        (map-set beneficiaries beneficiary-id
            (merge beneficiary-data {
                status: STATUS-VERIFIED,
                verification-date: (some burn-block-height),
                verified-by: (some caller)
            })
        )
        
        (ok true)
    )
)

;; Allocate relief funds to verified beneficiary
(define-public (allocate-relief (beneficiary-id uint) (amount uint) (proposal-ref (optional uint)))
    (let
        (
            (caller tx-sender)
            (beneficiary-data (unwrap! (map-get? beneficiaries beneficiary-id) ERR-BENEFICIARY-NOT-FOUND))
            (available-funds (- (var-get total-balance) (var-get emergency-reserve)))
            (current-allocated (var-get total-allocated))
        )
        ;; Validate allocation
        (asserts! (is-eq caller (var-get fund-admin)) ERR-NOT-AUTHORIZED)
        (asserts! (var-get operations-enabled) ERR-FUNDS-LOCKED)
        (asserts! (is-eq (get status beneficiary-data) STATUS-VERIFIED) ERR-INVALID-BENEFICIARY)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (<= amount MAX-INDIVIDUAL-ALLOCATION) ERR-INVALID-AMOUNT)
        (asserts! (>= available-funds amount) ERR-INSUFFICIENT-FUNDS)
        
        ;; Create allocation record
        (let ((allocation-id (get allocated-amount beneficiary-data)))
            (map-set allocations allocation-id
                {
                    beneficiary-id: beneficiary-id,
                    amount: amount,
                    allocated-by: caller,
                    allocation-date: burn-block-height,
                    proposal-reference: proposal-ref,
                    disbursement-date: none,
                    status: STATUS-ALLOCATED
                }
            )
        )
        
        ;; Update beneficiary record
        (map-set beneficiaries beneficiary-id
            (merge beneficiary-data {
                allocated-amount: (+ (get allocated-amount beneficiary-data) amount),
                status: STATUS-ALLOCATED
            })
        )
        
        ;; Update global allocation tracking
        (var-set total-allocated (+ current-allocated amount))
        
        (ok amount)
    )
)

;; Disburse allocated funds to beneficiary
(define-public (disburse-funds (beneficiary-id uint) (amount uint))
    (let
        (
            (caller tx-sender)
            (beneficiary-data (unwrap! (map-get? beneficiaries beneficiary-id) ERR-BENEFICIARY-NOT-FOUND))
            (beneficiary-address (get address beneficiary-data))
            (allocated-amount (get allocated-amount beneficiary-data))
            (disbursed-amount (get disbursed-amount beneficiary-data))
            (available-for-disbursement (- allocated-amount disbursed-amount))
        )
        ;; Validate disbursement
        (asserts! (is-eq caller (var-get fund-admin)) ERR-NOT-AUTHORIZED)
        (asserts! (var-get operations-enabled) ERR-FUNDS-LOCKED)
        (asserts! (is-eq (get status beneficiary-data) STATUS-ALLOCATED) ERR-INVALID-BENEFICIARY)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (<= amount available-for-disbursement) ERR-INSUFFICIENT-FUNDS)
        
        ;; Process STX transfer (simulated)
        ;; (unwrap! (as-contract (stx-transfer? amount tx-sender beneficiary-address)) ERR-ALLOCATION-FAILED)
        
        ;; Update beneficiary record
        (map-set beneficiaries beneficiary-id
            (merge beneficiary-data {
                disbursed-amount: (+ disbursed-amount amount),
                status: (if (is-eq (+ disbursed-amount amount) allocated-amount) 
                    STATUS-COMPLETED 
                    STATUS-DISBURSED)
            })
        )
        
        ;; Update global disbursement tracking
        (var-set total-disbursed (+ (var-get total-disbursed) amount))
        (var-set total-balance (- (var-get total-balance) amount))
        
        (ok amount)
    )
)

;; Emergency withdrawal (admin only)
(define-public (emergency-withdrawal (amount uint) (recipient principal))
    (let
        (
            (caller tx-sender)
            (emergency-funds (var-get emergency-reserve))
        )
        ;; Only admin during emergency
        (asserts! (is-eq caller (var-get fund-admin)) ERR-NOT-AUTHORIZED)
        (asserts! (>= emergency-funds amount) ERR-INSUFFICIENT-FUNDS)
        
        ;; Process emergency withdrawal (simulated)
        ;; (unwrap! (as-contract (stx-transfer? amount tx-sender recipient)) ERR-ALLOCATION-FAILED)
        
        ;; Update emergency reserve
        (var-set emergency-reserve (- emergency-funds amount))
        (var-set total-balance (- (var-get total-balance) amount))
        
        (ok amount)
    )
)

;; Toggle fund operations (admin only)
(define-public (toggle-operations)
    (let
        (
            (caller tx-sender)
            (current-status (var-get operations-enabled))
        )
        (asserts! (is-eq caller (var-get fund-admin)) ERR-NOT-AUTHORIZED)
        (var-set operations-enabled (not current-status))
        (ok (not current-status))
    )
)

;; ===========================================
;; READ-ONLY FUNCTIONS
;; ===========================================

;; Get beneficiary information
(define-read-only (get-beneficiary-info (beneficiary-id uint))
    (map-get? beneficiaries beneficiary-id)
)

;; Get beneficiary by address
(define-read-only (get-beneficiary-by-address (address principal))
    (match (map-get? address-to-beneficiary address)
        beneficiary-id (map-get? beneficiaries beneficiary-id)
        none
    )
)

;; Get donation information
(define-read-only (get-donation-info (donation-id uint))
    (map-get? donations donation-id)
)

;; Get donor statistics
(define-read-only (get-donor-stats (donor principal))
    (map-get? donor-stats donor)
)

;; Get fund balance and statistics
(define-read-only (get-fund-stats)
    {
        total-balance: (var-get total-balance),
        total-donations-received: (var-get total-donations-received),
        total-allocated: (var-get total-allocated),
        total-disbursed: (var-get total-disbursed),
        emergency-reserve: (var-get emergency-reserve),
        next-beneficiary-id: (var-get next-beneficiary-id),
        operations-enabled: (var-get operations-enabled)
    }
)

;; Get daily donation stats
(define-read-only (get-daily-donations (target-height uint))
    (map-get? daily-donations target-height)
)

;; Calculate available funds for allocation
(define-read-only (get-available-funds)
    (- (var-get total-balance) (var-get emergency-reserve))
)

;; Get allocation information
(define-read-only (get-allocation-info (allocation-id uint))
    (map-get? allocations allocation-id)
)

;; Check fund utilization rate
(define-read-only (get-utilization-rate)
    (let 
        (
            (total-received (var-get total-donations-received))
            (disbursed-amount (var-get total-disbursed))
        )
        (if (> total-received u0)
            (/ (* disbursed-amount u10000) total-received)
            u0
        )
    )
)

;; ===========================================
;; PRIVATE FUNCTIONS
;; ===========================================

;; Calculate relief amount based on family size and disaster severity
(define-private (calculate-relief-amount (family-size uint) (disaster-severity uint))
    (let
        (
            (base-amount u50000) ;; 0.05 STX base
            (family-multiplier (+ u100 (* family-size u25))) ;; 25% per family member
            (severity-multiplier (+ u100 (* disaster-severity u50))) ;; 50% per severity level
        )
        (/ (* (* base-amount family-multiplier) severity-multiplier) u10000)
    )
)

