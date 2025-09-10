;; GemChest - Secure Digital Vault
;; A secure way to lock STX and fungible tokens with trusted guardian protection system

(define-data-var vault-master principal tx-sender)

;; Constants for validation
(define-constant MIN-LOCK-DURATION u144) ;; Minimum 1 day lock period (assuming 144 blocks per day)
(define-constant MAX-LOCK-DURATION u52560) ;; Maximum 1 year lock period
(define-constant MIN-RECOVERY-PERIOD u144) ;; Minimum 1 day recovery period
(define-constant DEFAULT-RECOVERY-PERIOD u4320) ;; Default 30 days recovery period

;; Guardian Status
(define-constant GUARDIAN-TRUSTED u1)
(define-constant GUARDIAN-PROBATION u2)
(define-constant GUARDIAN-DISMISSED u0)

;; Gem Chest structure
(define-map gem-chests
    { owner: principal }
    {
        gems: uint,
        unlock-height: uint,
        lock-duration: uint,
        guardian: (optional principal),
        guardian-status: uint,
        recovery-period: uint,
        last-activity: uint,
        gem-type: (string-ascii 32)
    }
)

;; Error codes
(define-constant ERR-ACCESS-DENIED (err u100))
(define-constant ERR-NO-CHEST (err u101))
(define-constant ERR-CHEST-EXISTS (err u102))
(define-constant ERR-STILL-LOCKED (err u103))
(define-constant ERR-RECOVERY-EXPIRED (err u104))
(define-constant ERR-INSUFFICIENT-GEMS (err u105))
(define-constant ERR-INVALID-LOCK-DURATION (err u106))
(define-constant ERR-EXTENSION-TOO-SHORT (err u107))
(define-constant ERR-INVALID-GUARDIAN (err u108))
(define-constant ERR-NO-GUARDIAN (err u109))
(define-constant ERR-GUARDIAN-NOT-TRUSTED (err u110))

;; Read-only functions
(define-read-only (get-chest-details (owner principal))
    (map-get? gem-chests { owner: owner })
)

(define-read-only (is-unlocked (owner principal))
    (let (
        (chest (unwrap! (get-chest-details owner) false))
        (current-height stacks-block-height)
    )
    (>= current-height (get unlock-height chest)))
)

(define-read-only (get-remaining-lock-time (owner principal))
    (let (
        (chest (unwrap! (get-chest-details owner) u0))
        (current-height stacks-block-height)
    )
    (if (>= current-height (get unlock-height chest))
        u0
        (- (get unlock-height chest) current-height)))
)

(define-read-only (can-perform-guardian-recovery (owner principal) (guardian principal))
    (let (
        (chest (unwrap! (get-chest-details owner) false))
        (current-height stacks-block-height)
        (recovery-deadline (+ (get unlock-height chest) (get recovery-period chest)))
        (inactivity-duration (- current-height (get last-activity chest)))
    )
    (and
        (is-eq (some guardian) (get guardian chest))
        (is-eq (get guardian-status chest) GUARDIAN-TRUSTED)
        (or 
            (>= current-height recovery-deadline)
            (>= inactivity-duration (get recovery-period chest))
        )
    ))
)

;; Public functions
(define-public (create-chest (lock-duration uint) (guardian (optional principal)) (recovery-period uint))
    (let (
        (unlock-height (+ stacks-block-height lock-duration))
        (actual-recovery-period (if (< recovery-period MIN-RECOVERY-PERIOD) 
                                DEFAULT-RECOVERY-PERIOD 
                                recovery-period))
    )
    (asserts! (is-none (get-chest-details tx-sender)) ERR-CHEST-EXISTS)
    (asserts! (and (>= lock-duration MIN-LOCK-DURATION) (<= lock-duration MAX-LOCK-DURATION)) ERR-INVALID-LOCK-DURATION)
    
    (map-set gem-chests
        { owner: tx-sender }
        {
            gems: u0,
            unlock-height: unlock-height,
            lock-duration: lock-duration,
            guardian: guardian,
            guardian-status: (if (is-some guardian) GUARDIAN-TRUSTED GUARDIAN-DISMISSED),
            recovery-period: actual-recovery-period,
            last-activity: stacks-block-height,
            gem-type: "STX"
        }
    )
    (ok true))
)

(define-public (extend-lock (additional-blocks uint))
    (let (
        (chest (unwrap! (get-chest-details tx-sender) ERR-NO-CHEST))
        (current-height stacks-block-height)
        (new-unlock-height (+ (get unlock-height chest) additional-blocks))
        (new-duration (+ (get lock-duration chest) additional-blocks))
    )
    (asserts! (>= additional-blocks MIN-LOCK-DURATION) ERR-EXTENSION-TOO-SHORT)
    (asserts! (<= new-duration MAX-LOCK-DURATION) ERR-INVALID-LOCK-DURATION)
    
    (map-set gem-chests
        { owner: tx-sender }
        (merge chest {
            unlock-height: new-unlock-height,
            lock-duration: new-duration,
            last-activity: stacks-block-height
        })
    )
    (ok true))
)

(define-public (appoint-guardian (new-guardian (optional principal)))
    (let (
        (chest (unwrap! (get-chest-details tx-sender) ERR-NO-CHEST))
    )
    (map-set gem-chests
        { owner: tx-sender }
        (merge chest {
            guardian: new-guardian,
            guardian-status: (if (is-some new-guardian) GUARDIAN-TRUSTED GUARDIAN-DISMISSED),
            last-activity: stacks-block-height
        })
    )
    (ok true))
)

(define-public (deposit-gems (amount uint))
    (let (
        (chest (unwrap! (get-chest-details tx-sender) ERR-NO-CHEST))
    )
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set gem-chests
        { owner: tx-sender }
        (merge chest {
            gems: (+ (get gems chest) amount),
            last-activity: stacks-block-height
        })
    )
    (ok true))
)

(define-public (withdraw-gems (amount uint))
    (let (
        (chest (unwrap! (get-chest-details tx-sender) ERR-NO-CHEST))
        (current-height stacks-block-height)
    )
    (asserts! (>= current-height (get unlock-height chest)) ERR-STILL-LOCKED)
    (asserts! (<= amount (get gems chest)) ERR-INSUFFICIENT-GEMS)
    
    (try! (as-contract (stx-transfer? amount (as-contract tx-sender) tx-sender)))
    (map-set gem-chests
        { owner: tx-sender }
        (merge chest {
            gems: (- (get gems chest) amount),
            last-activity: stacks-block-height
        })
    )
    (ok true))
)

(define-public (guardian-recovery (owner principal))
    (let (
        (chest (unwrap! (get-chest-details owner) ERR-NO-CHEST))
        (current-height stacks-block-height)
        (recovery-deadline (+ (get unlock-height chest) (get recovery-period chest)))
        (inactivity-duration (- current-height (get last-activity chest)))
    )
    ;; Verify guardian status and conditions
    (asserts! (is-some (get guardian chest)) ERR-NO-GUARDIAN)
    (asserts! (is-eq (some tx-sender) (get guardian chest)) ERR-ACCESS-DENIED)
    (asserts! (is-eq (get guardian-status chest) GUARDIAN-TRUSTED) ERR-GUARDIAN-NOT-TRUSTED)
    (asserts! (or 
        (>= current-height recovery-deadline)
        (>= inactivity-duration (get recovery-period chest))
    ) ERR-STILL-LOCKED)
    
    ;; Transfer gems and close chest
    (try! (as-contract (stx-transfer? (get gems chest) (as-contract tx-sender) tx-sender)))
    (map-delete gem-chests { owner: owner })
    (ok true))
)

(define-public (update-activity)
    (let (
        (chest (unwrap! (get-chest-details tx-sender) ERR-NO-CHEST))
    )
    (map-set gem-chests
        { owner: tx-sender }
        (merge chest { last-activity: stacks-block-height })
    )
    (ok true))
)