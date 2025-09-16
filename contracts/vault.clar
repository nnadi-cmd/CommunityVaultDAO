;; CommunityVault DAO Contract - Decentralized Governance System
;; Implements comprehensive DAO functionality with enhanced security and community-driven features

;; Constants
(define-constant ADMIN tx-sender)
(define-constant ERR-UNAUTHORIZED (err u200))
(define-constant ERR-MOTION-NOT-FOUND (err u201))
(define-constant ERR-INVALID-CHOICE (err u202))
(define-constant ERR-DUPLICATE-VOTE (err u203))
(define-constant ERR-VOTING-CLOSED (err u204))
(define-constant ERR-ALREADY-FINALIZED (err u205))
(define-constant ERR-MOTION-FAILED (err u206))
(define-constant ERR-ZERO-TRANSFER (err u207))
(define-constant ERR-PARTICIPATION-TOO_LOW (err u208))
(define-constant ERR-INVALID-MOTION (err u209))
(define-constant ERR-COOLDOWN-ACTIVE (err u210))

;; Configuration
(define-constant GOVERNANCE-DURATION u288) ;; ~48 hours in blocks
(define-constant MIN-STAKE-REQUIRED u50000) ;; Minimum tokens needed to submit motion
(define-constant PARTICIPATION-FLOOR u250000) ;; Minimum total votes for validity
(define-constant MIN-CONTENT-LENGTH u15)
(define-constant MOTION-COOLDOWN u144) ;; ~24 hours cooldown between motions

;; State Variables
(define-data-var token-circulation uint u2000000)
(define-data-var motion-counter uint u0)
(define-data-var system-frozen bool false)
(define-data-var recent-motion-block uint u0)

;; Storage Maps
(define-map community-motions
    uint
    {
        subject: (string-ascii 120),
        details: (string-ascii 600),
        creator: principal,
        voting-start: uint,
        voting-end: uint,
        support-votes: uint,
        oppose-votes: uint,
        finalized: bool,
        cancelled: bool,
        time-delay: uint,
        participation-count: uint
    }
)

(define-map member-stakes principal uint)
(define-map governance-choices 
    {motion-id: uint, member: principal} 
    {stake-amount: uint, supports: bool}
)

;; Access control helper
(define-private (is-admin)
    (is-eq tx-sender ADMIN)
)

;; System control
(define-public (freeze-system (frozen bool))
    (begin
        (asserts! (is-admin) ERR-UNAUTHORIZED)
        (var-set system-frozen frozen)
        (ok true)
    )
)

;; Enhanced token transfer with validation
(define-public (stake-transfer (amount uint) (receiver principal))
    (begin
        (asserts! (not (var-get system-frozen)) ERR-UNAUTHORIZED)
        (asserts! (> amount u0) ERR-ZERO-TRANSFER)
        (asserts! (not (is-eq tx-sender receiver)) ERR-INVALID-CHOICE)
        
        (let ((current-stake (default-to u0 (map-get? member-stakes tx-sender))))
            (asserts! (>= current-stake amount) (err u1))
            
            (map-set member-stakes tx-sender (- current-stake amount))
            (map-set member-stakes receiver (+ (default-to u0 (map-get? member-stakes receiver)) amount))
            (ok true)
        )
    )
)

;; Submit new governance motion with validation
(define-public (submit-motion (subject (string-ascii 120)) (details (string-ascii 600)) (time-delay uint))
    (begin
        (asserts! (not (var-get system-frozen)) ERR-UNAUTHORIZED)
        (asserts! (>= (len details) MIN-CONTENT-LENGTH) ERR-INVALID-MOTION)
        (asserts! (>= (get-member-stake tx-sender) MIN-STAKE-REQUIRED) ERR-UNAUTHORIZED)
        (asserts! (>= (- block-height (var-get recent-motion-block)) MOTION-COOLDOWN) ERR-COOLDOWN-ACTIVE)
        
        (let (
            (motion-id (var-get motion-counter))
            (voting-start block-height)
            (voting-end (+ block-height GOVERNANCE-DURATION))
        )
            (map-set community-motions motion-id {
                subject: subject,
                details: details,
                creator: tx-sender,
                voting-start: voting-start,
                voting-end: voting-end,
                support-votes: u0,
                oppose-votes: u0,
                finalized: false,
                cancelled: false,
                time-delay: time-delay,
                participation-count: u0
            })
            (var-set motion-counter (+ motion-id u1))
            (var-set recent-motion-block block-height)
            (ok motion-id)
        )
    )
)

;; Cast governance vote with enhanced tracking
(define-public (cast-vote (motion-id uint) (supports bool))
    (begin
        (asserts! (not (var-get system-frozen)) ERR-UNAUTHORIZED)
        
        (let (
            (motion-data (unwrap! (map-get? community-motions motion-id) ERR-MOTION-NOT-FOUND))
            (member-voting-power (default-to u0 (map-get? member-stakes tx-sender)))
        )
            (asserts! (>= block-height (get voting-start motion-data)) ERR-INVALID-CHOICE)
            (asserts! (<= block-height (get voting-end motion-data)) ERR-VOTING-CLOSED)
            (asserts! (not (get cancelled motion-data)) ERR-VOTING-CLOSED)
            (asserts! (is-none (map-get? governance-choices {motion-id: motion-id, member: tx-sender})) ERR-DUPLICATE-VOTE)
            (asserts! (> member-voting-power u0) ERR-UNAUTHORIZED)
            
            (map-set governance-choices {motion-id: motion-id, member: tx-sender} 
                {stake-amount: member-voting-power, supports: supports})
                
            (map-set community-motions motion-id 
                (merge motion-data {
                    support-votes: (if supports (+ (get support-votes motion-data) member-voting-power) (get support-votes motion-data)),
                    oppose-votes: (if supports (get oppose-votes motion-data) (+ (get oppose-votes motion-data) member-voting-power)),
                    participation-count: (+ (get participation-count motion-data) member-voting-power)
                }))
            
            (ok true)
        )
    )
)

;; Cancel pending motion
(define-public (cancel-motion (motion-id uint))
    (let (
        (motion-data (unwrap! (map-get? community-motions motion-id) ERR-MOTION-NOT-FOUND))
    )
        (asserts! (or (is-admin) (is-eq tx-sender (get creator motion-data))) ERR-UNAUTHORIZED)
        (asserts! (not (get finalized motion-data)) ERR-ALREADY-FINALIZED)
        (asserts! (<= block-height (get voting-end motion-data)) ERR-VOTING-CLOSED)
        
        (map-set community-motions motion-id (merge motion-data {cancelled: true}))
        (ok true)
    )
)

;; Finalize motion with comprehensive validation
(define-public (finalize-motion (motion-id uint))
    (let (
        (motion-data (unwrap! (map-get? community-motions motion-id) ERR-MOTION-NOT-FOUND))
    )
        (asserts! (not (var-get system-frozen)) ERR-UNAUTHORIZED)
        (asserts! (> block-height (+ (get voting-end motion-data) (get time-delay motion-data))) ERR-MOTION-NOT-FOUND)
        (asserts! (not (get finalized motion-data)) ERR-ALREADY-FINALIZED)
        (asserts! (not (get cancelled motion-data)) ERR-VOTING-CLOSED)
        (asserts! (>= (get participation-count motion-data) PARTICIPATION-FLOOR) ERR-PARTICIPATION-TOO_LOW)
        (asserts! (> (get support-votes motion-data) (get oppose-votes motion-data)) ERR-MOTION-FAILED)
        
        (begin
            (map-set community-motions motion-id (merge motion-data {finalized: true}))
            ;; Custom execution logic can be added here
            (ok true)
        )
    )
)

;; Query functions
(define-read-only (get-motion-details (motion-id uint))
    (map-get? community-motions motion-id)
)

(define-read-only (get-member-vote (motion-id uint) (member principal))
    (map-get? governance-choices {motion-id: motion-id, member: member})
)

(define-read-only (get-member-stake (member principal))
    (default-to u0 (map-get? member-stakes member))
)

(define-read-only (get-motion-count)
    (var-get motion-counter)
)

(define-read-only (is-system-frozen)
    (var-get system-frozen)
)