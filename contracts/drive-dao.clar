;; DriveDAO - Decentralized Truck Driver DAO
;; Manage collective freight earnings for truck drivers

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-member (err u101))
(define-constant err-already-member (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-proposal-not-found (err u105))
(define-constant err-already-voted (err u106))
(define-constant err-proposal-not-active (err u107))
(define-constant err-proposal-not-passed (err u108))
(define-constant err-no-members (err u109))
(define-constant err-invalid-proposal (err u110))
(define-constant err-proposal-already-executed (err u111))

;; Data Variables
(define-data-var total-members uint u0)
(define-data-var total-pool uint u0)
(define-data-var total-contributions uint u0)
(define-data-var proposal-counter uint u0)
(define-data-var min-voting-threshold uint u51) ;; 51% required to pass

;; Data Maps
(define-map members 
    principal 
    {
        joined-at: uint,
        total-contributed: uint,
        jobs-completed: uint,
        is-active: bool,
        last-activity: uint
    }
)

(define-map freight-jobs
    uint
    {
        driver: principal,
        amount: uint,
        timestamp: uint,
        job-id: uint
    }
)

(define-map proposals
    uint
    {
        proposer: principal,
        description: (string-ascii 256),
        amount: uint,
        recipient: principal,
        votes-for: uint,
        votes-against: uint,
        status: (string-ascii 20),
        created-at: uint,
        executed: bool,
        total-voters: uint
    }
)

(define-map proposal-votes
    {proposal-id: uint, voter: principal}
    {vote: bool, weight: uint}
)

(define-map member-jobs
    principal
    uint
)

;; Private Functions

(define-private (calculate-voting-weight (member principal))
    (let
        (
            (member-data (unwrap! (map-get? members member) u0))
        )
        (get total-contributed member-data)
    )
)

(define-private (is-proposal-passed (proposal-id uint))
    (let
        (
            (proposal-data (unwrap! (map-get? proposals proposal-id) false))
            (votes-for (get votes-for proposal-data))
            (votes-against (get votes-against proposal-data))
            (total-votes (+ votes-for votes-against))
        )
        (if (> total-votes u0)
            (>= (* votes-for u100) (* total-votes (var-get min-voting-threshold)))
            false
        )
    )
)


;; Public Functions

;; Register as a new member of the DAO
(define-public (register-member)
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-none (map-get? members caller)) err-already-member)
        (map-set members caller
            {
                joined-at: stacks-block-height,
                total-contributed: u0,
                jobs-completed: u0,
                is-active: true,
                last-activity: stacks-block-height
            }
        )
        (map-set member-jobs caller u0)
        (var-set total-members (+ (var-get total-members) u1))
        (ok true)
    )
)

;; Record a completed freight job and add earnings to pool
(define-public (record-freight-job (amount uint))
    (let
        (
            (caller tx-sender)
            (member-data (unwrap! (map-get? members caller) err-not-member))
            (current-jobs (default-to u0 (map-get? member-jobs caller)))
            (job-counter (+ current-jobs u1))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (get is-active member-data) err-not-member)
        
        ;; Update member data
        (map-set members caller
            (merge member-data 
                {
                    total-contributed: (+ (get total-contributed member-data) amount),
                    jobs-completed: (+ (get jobs-completed member-data) u1),
                    last-activity: stacks-block-height
                }
            )
        )
        
        ;; Record the freight job
        (map-set freight-jobs job-counter
            {
                driver: caller,
                amount: amount,
                timestamp: stacks-block-height,
                job-id: job-counter
            }
        )
        
        ;; Update member job counter
        (map-set member-jobs caller job-counter)
        
        ;; Update pool totals
        (var-set total-pool (+ (var-get total-pool) amount))
        (var-set total-contributions (+ (var-get total-contributions) amount))
        
        (ok job-counter)
    )
)

;; Create a proposal for fund withdrawal or decision
(define-public (create-proposal (description (string-ascii 256)) (amount uint) (recipient principal))
    (let
        (
            (caller tx-sender)
            (member-data (unwrap! (map-get? members caller) err-not-member))
            (proposal-id (+ (var-get proposal-counter) u1))
        )
        (asserts! (get is-active member-data) err-not-member)
        (asserts! (<= amount (var-get total-pool)) err-insufficient-funds)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (> (len description) u0) err-invalid-proposal)
        
        (map-set proposals proposal-id
            {
                proposer: caller,
                description: description,
                amount: amount,
                recipient: recipient,
                votes-for: u0,
                votes-against: u0,
                status: "active",
                created-at: stacks-block-height,
                executed: false,
                total-voters: u0
            }
        )
        
        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

;; Vote on an active proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
    (let
        (
            (caller tx-sender)
            (member-data (unwrap! (map-get? members caller) err-not-member))
            (proposal-data (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (voting-weight (calculate-voting-weight caller))
        )
        (asserts! (get is-active member-data) err-not-member)
        (asserts! (is-eq (get status proposal-data) "active") err-proposal-not-active)
        (asserts! (is-none (map-get? proposal-votes {proposal-id: proposal-id, voter: caller})) err-already-voted)
        (asserts! (> voting-weight u0) err-not-member)
        
        ;; Record the vote
        (map-set proposal-votes {proposal-id: proposal-id, voter: caller}
            {vote: vote-for, weight: voting-weight}
        )
        
        ;; Update proposal vote counts
        (map-set proposals proposal-id
            (merge proposal-data
                {
                    votes-for: (if vote-for 
                        (+ (get votes-for proposal-data) voting-weight)
                        (get votes-for proposal-data)
                    ),
                    votes-against: (if vote-for
                        (get votes-against proposal-data)
                        (+ (get votes-against proposal-data) voting-weight)
                    ),
                    total-voters: (+ (get total-voters proposal-data) u1)
                }
            )
        )
        
        (ok true)
    )
)

;; Execute a passed proposal
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (caller tx-sender)
            (proposal-data (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (member-data (unwrap! (map-get? members caller) err-not-member))
        )
        (asserts! (get is-active member-data) err-not-member)
        (asserts! (is-eq (get status proposal-data) "active") err-proposal-not-active)
        (asserts! (not (get executed proposal-data)) err-proposal-already-executed)
        (asserts! (is-proposal-passed proposal-id) err-proposal-not-passed)
        (asserts! (<= (get amount proposal-data) (var-get total-pool)) err-insufficient-funds)
        
        ;; Update proposal status
        (map-set proposals proposal-id
            (merge proposal-data
                {
                    status: "executed",
                    executed: true
                }
            )
        )
        
        ;; Deduct from pool
        (var-set total-pool (- (var-get total-pool) (get amount proposal-data)))
        
        (ok true)
    )
)

;; Distribute earnings to a member based on their contribution
(define-public (claim-earnings)
    (let
        (
            (caller tx-sender)
            (member-data (unwrap! (map-get? members caller) err-not-member))
            (total-contrib (var-get total-contributions))
            (member-contrib (get total-contributed member-data))
            (pool-amount (var-get total-pool))
        )
        (asserts! (get is-active member-data) err-not-member)
        (asserts! (> member-contrib u0) err-invalid-amount)
        (asserts! (> total-contrib u0) err-no-members)
        (asserts! (> pool-amount u0) err-insufficient-funds)
        
        (let
            (
                (member-share (/ (* pool-amount member-contrib) total-contrib))
            )
            (asserts! (> member-share u0) err-invalid-amount)
            (asserts! (<= member-share pool-amount) err-insufficient-funds)
            
            ;; Update pool
            (var-set total-pool (- pool-amount member-share))
            
            (ok member-share)
        )
    )
)

;; Deactivate a member (admin only)
(define-public (deactivate-member (member principal))
    (let
        (
            (member-data (unwrap! (map-get? members member) err-not-member))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (map-set members member
            (merge member-data {is-active: false})
        )
        (ok true)
    )
)

;; Reactivate a member (admin only)
(define-public (reactivate-member (member principal))
    (let
        (
            (member-data (unwrap! (map-get? members member) err-not-member))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (map-set members member
            (merge member-data {is-active: true, last-activity: stacks-block-height})
        )
        (ok true)
    )
)

;; Update minimum voting threshold (admin only)
(define-public (update-voting-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (and (> new-threshold u0) (<= new-threshold u100)) err-invalid-amount)
        (var-set min-voting-threshold new-threshold)
        (ok true)
    )
)

;; Read-only Functions

;; Get member information
(define-read-only (get-member-info (member principal))
    (map-get? members member)
)

;; Check if address is a member
(define-read-only (is-member (address principal))
    (is-some (map-get? members address))
)

;; Get total pool amount
(define-read-only (get-total-pool)
    (ok (var-get total-pool))
)

;; Get total members count
(define-read-only (get-total-members)
    (ok (var-get total-members))
)

;; Get proposal details
(define-read-only (get-proposal-details (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get freight job details
(define-read-only (get-freight-job (job-id uint))
    (map-get? freight-jobs job-id)
)

;; Calculate member's earnings share
(define-read-only (get-member-share (member principal))
    (let
        (
            (member-data (unwrap! (map-get? members member) (ok u0)))
            (total-contrib (var-get total-contributions))
            (member-contrib (get total-contributed member-data))
            (pool-amount (var-get total-pool))
        )
        (if (and (> total-contrib u0) (> member-contrib u0))
            (ok (/ (* pool-amount member-contrib) total-contrib))
            (ok u0)
        )
    )
)

;; Get member's vote on a proposal
(define-read-only (get-member-vote (proposal-id uint) (member principal))
    (map-get? proposal-votes {proposal-id: proposal-id, voter: member})
)

;; Get total contributions
(define-read-only (get-total-contributions)
    (ok (var-get total-contributions))
)

;; Get current voting threshold
(define-read-only (get-voting-threshold)
    (ok (var-get min-voting-threshold))
)

;; Get proposal count
(define-read-only (get-proposal-count)
    (ok (var-get proposal-counter))
)

;; Get member's total jobs
(define-read-only (get-member-job-count (member principal))
    (ok (default-to u0 (map-get? member-jobs member)))
)

;; Check if proposal passed
(define-read-only (check-proposal-status (proposal-id uint))
    (ok (is-proposal-passed proposal-id))
)

