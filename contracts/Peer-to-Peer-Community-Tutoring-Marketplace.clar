(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_FOUND (err u404))
(define-constant ERR_UNAUTHORIZED (err u401))
(define-constant ERR_ALREADY_EXISTS (err u409))
(define-constant ERR_INVALID_AMOUNT (err u400))
(define-constant ERR_SESSION_NOT_ACTIVE (err u410))
(define-constant ERR_ALREADY_COMPLETED (err u411))
(define-constant ERR_INSUFFICIENT_BALANCE (err u412))
(define-constant ERR_INVALID_RATING (err u413))
(define-constant ERR_DISPUTE_ACTIVE (err u414))
(define-constant ERR_CANNOT_CANCEL (err u415))

(define-data-var next-tutor-id uint u1)
(define-data-var next-session-id uint u1)
(define-data-var next-dispute-id uint u1)
(define-data-var platform-fee-rate uint u250)
(define-data-var cancellation-penalty-rate uint u1000)

(define-map tutors
    uint
    {
        owner: principal,
        name: (string-ascii 50),
        subject: (string-ascii 30),
        rate: uint,
        rating: uint,
        total-sessions: uint,
        active: bool,
    }
)

(define-map tutor-by-owner
    principal
    uint
)

(define-map sessions
    uint
    {
        tutor-id: uint,
        student: principal,
        amount: uint,
        duration: uint,
        status: (string-ascii 20),
        created-at: uint,
        completed-at: (optional uint),
        rating: (optional uint),
        review: (optional (string-ascii 200)),
    }
)

(define-map session-payments
    uint
    uint
)

(define-map disputes
    uint
    {
        session-id: uint,
        complainant: principal,
        reason: (string-ascii 200),
        status: (string-ascii 20),
        created-at: uint,
        resolved-at: (optional uint),
    }
)

(define-map user-balances
    principal
    uint
)

(define-public (register-tutor
        (name (string-ascii 50))
        (subject (string-ascii 30))
        (rate uint)
    )
    (let (
            (tutor-id (var-get next-tutor-id))
            (existing-tutor (map-get? tutor-by-owner tx-sender))
        )
        (asserts! (is-none existing-tutor) ERR_ALREADY_EXISTS)
        (asserts! (> rate u0) ERR_INVALID_AMOUNT)
        (map-set tutors tutor-id {
            owner: tx-sender,
            name: name,
            subject: subject,
            rate: rate,
            rating: u0,
            total-sessions: u0,
            active: true,
        })
        (map-set tutor-by-owner tx-sender tutor-id)
        (var-set next-tutor-id (+ tutor-id u1))
        (ok tutor-id)
    )
)

(define-public (update-tutor-rate (new-rate uint))
    (let ((tutor-id-opt (map-get? tutor-by-owner tx-sender)))
        (asserts! (is-some tutor-id-opt) ERR_NOT_FOUND)
        (asserts! (> new-rate u0) ERR_INVALID_AMOUNT)
        (let (
                (tutor-id (unwrap-panic tutor-id-opt))
                (tutor-data (unwrap-panic (map-get? tutors tutor-id)))
            )
            (map-set tutors tutor-id (merge tutor-data { rate: new-rate }))
            (ok true)
        )
    )
)

(define-public (book-session
        (tutor-id uint)
        (duration uint)
    )
    (let (
            (session-id (var-get next-session-id))
            (tutor-opt (map-get? tutors tutor-id))
        )
        (asserts! (is-some tutor-opt) ERR_NOT_FOUND)
        (let (
                (tutor (unwrap-panic tutor-opt))
                (total-cost (* (get rate tutor) duration))
                (platform-fee (/ (* total-cost (var-get platform-fee-rate)) u10000))
                (tutor-amount (- total-cost platform-fee))
                (user-balance (default-to u0 (map-get? user-balances tx-sender)))
            )
            (asserts! (get active tutor) ERR_NOT_FOUND)
            (asserts! (>= user-balance total-cost) ERR_INSUFFICIENT_BALANCE)
            (asserts! (> duration u0) ERR_INVALID_AMOUNT)
            (map-set user-balances tx-sender (- user-balance total-cost))
            (map-set session-payments session-id tutor-amount)
            (map-set sessions session-id {
                tutor-id: tutor-id,
                student: tx-sender,
                amount: total-cost,
                duration: duration,
                status: "booked",
                created-at: stacks-block-height,
                completed-at: none,
                rating: none,
                review: none,
            })
            (var-set next-session-id (+ session-id u1))
            (ok session-id)
        )
    )
)

(define-public (cancel-session (session-id uint))
    (let ((session-opt (map-get? sessions session-id)))
        (asserts! (is-some session-opt) ERR_NOT_FOUND)
        (let (
                (session (unwrap-panic session-opt))
                (tutor-opt (map-get? tutors (get tutor-id session)))
            )
            (asserts! (is-some tutor-opt) ERR_NOT_FOUND)
            (let (
                    (tutor (unwrap-panic tutor-opt))
                    (session-amount (get amount session))
                    (penalty (/ (* session-amount (var-get cancellation-penalty-rate))
                        u10000
                    ))
                    (refund-amount (- session-amount penalty))
                    (student-balance (default-to u0 (map-get? user-balances (get student session))))
                    (tutor-balance (default-to u0 (map-get? user-balances (get owner tutor))))
                )
                (asserts! (is-eq tx-sender (get student session))
                    ERR_UNAUTHORIZED
                )
                (asserts! (is-eq (get status session) "booked") ERR_CANNOT_CANCEL)
                (map-set user-balances (get student session)
                    (+ student-balance refund-amount)
                )
                (map-set user-balances (get owner tutor)
                    (+ tutor-balance penalty)
                )
                (map-set sessions session-id
                    (merge session {
                        status: "cancelled",
                        completed-at: (some stacks-block-height),
                    })
                )
                (ok {
                    refund: refund-amount,
                    penalty: penalty,
                })
            )
        )
    )
)

(define-public (complete-session (session-id uint))
    (let ((session-opt (map-get? sessions session-id)))
        (asserts! (is-some session-opt) ERR_NOT_FOUND)
        (let (
                (session (unwrap-panic session-opt))
                (tutor-opt (map-get? tutors (get tutor-id session)))
            )
            (asserts! (is-some tutor-opt) ERR_NOT_FOUND)
            (let (
                    (tutor (unwrap-panic tutor-opt))
                    (tutor-amount (default-to u0 (map-get? session-payments session-id)))
                    (tutor-balance (default-to u0 (map-get? user-balances (get owner tutor))))
                )
                (asserts! (is-eq tx-sender (get owner tutor)) ERR_UNAUTHORIZED)
                (asserts! (is-eq (get status session) "booked")
                    ERR_SESSION_NOT_ACTIVE
                )
                (map-set user-balances (get owner tutor)
                    (+ tutor-balance tutor-amount)
                )
                (map-set sessions session-id
                    (merge session {
                        status: "completed",
                        completed-at: (some stacks-block-height),
                    })
                )
                (map-set tutors (get tutor-id session)
                    (merge tutor { total-sessions: (+ (get total-sessions tutor) u1) })
                )
                (ok true)
            )
        )
    )
)

(define-public (rate-session
        (session-id uint)
        (rating uint)
        (review (string-ascii 200))
    )
    (let ((session-opt (map-get? sessions session-id)))
        (asserts! (is-some session-opt) ERR_NOT_FOUND)
        (let ((session (unwrap-panic session-opt)))
            (asserts! (is-eq tx-sender (get student session)) ERR_UNAUTHORIZED)
            (asserts! (is-eq (get status session) "completed")
                ERR_ALREADY_COMPLETED
            )
            (asserts! (and (>= rating u1) (<= rating u5)) ERR_INVALID_RATING)
            (asserts! (is-none (get rating session)) ERR_ALREADY_EXISTS)
            (let ((tutor-opt (map-get? tutors (get tutor-id session))))
                (asserts! (is-some tutor-opt) ERR_NOT_FOUND)
                (let (
                        (tutor (unwrap-panic tutor-opt))
                        (current-rating (get rating tutor))
                        (total-sessions (get total-sessions tutor))
                        (new-rating (if (is-eq current-rating u0)
                            rating
                            (/
                                (+ (* current-rating (- total-sessions u1))
                                    rating
                                )
                                total-sessions
                            )
                        ))
                    )
                    (map-set sessions session-id
                        (merge session {
                            rating: (some rating),
                            review: (some review),
                        })
                    )
                    (map-set tutors (get tutor-id session)
                        (merge tutor { rating: new-rating })
                    )
                    (ok true)
                )
            )
        )
    )
)

(define-public (create-dispute
        (session-id uint)
        (reason (string-ascii 200))
    )
    (let (
            (session-opt (map-get? sessions session-id))
            (dispute-id (var-get next-dispute-id))
        )
        (asserts! (is-some session-opt) ERR_NOT_FOUND)
        (let (
                (session (unwrap-panic session-opt))
                (tutor-opt (map-get? tutors (get tutor-id session)))
            )
            (asserts! (is-some tutor-opt) ERR_NOT_FOUND)
            (let ((tutor (unwrap-panic tutor-opt)))
                (asserts!
                    (or (is-eq tx-sender (get student session)) (is-eq tx-sender (get owner tutor)))
                    ERR_UNAUTHORIZED
                )
                (map-set disputes dispute-id {
                    session-id: session-id,
                    complainant: tx-sender,
                    reason: reason,
                    status: "open",
                    created-at: stacks-block-height,
                    resolved-at: none,
                })
                (var-set next-dispute-id (+ dispute-id u1))
                (ok dispute-id)
            )
        )
    )
)

(define-public (resolve-dispute
        (dispute-id uint)
        (resolution (string-ascii 20))
    )
    (let ((dispute-opt (map-get? disputes dispute-id)))
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (is-some dispute-opt) ERR_NOT_FOUND)
        (let ((dispute (unwrap-panic dispute-opt)))
            (asserts! (is-eq (get status dispute) "open") ERR_ALREADY_COMPLETED)
            (map-set disputes dispute-id
                (merge dispute {
                    status: resolution,
                    resolved-at: (some stacks-block-height),
                })
            )
            (ok true)
        )
    )
)

(define-public (deposit-funds (amount uint))
    (let ((current-balance (default-to u0 (map-get? user-balances tx-sender))))
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (map-set user-balances tx-sender (+ current-balance amount))
        (ok true)
    )
)

(define-public (withdraw-funds (amount uint))
    (let ((current-balance (default-to u0 (map-get? user-balances tx-sender))))
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (>= current-balance amount) ERR_INSUFFICIENT_BALANCE)
        (map-set user-balances tx-sender (- current-balance amount))
        (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
        (ok true)
    )
)

(define-public (toggle-tutor-status)
    (let ((tutor-id-opt (map-get? tutor-by-owner tx-sender)))
        (asserts! (is-some tutor-id-opt) ERR_NOT_FOUND)
        (let (
                (tutor-id (unwrap-panic tutor-id-opt))
                (tutor-data (unwrap-panic (map-get? tutors tutor-id)))
            )
            (map-set tutors tutor-id
                (merge tutor-data { active: (not (get active tutor-data)) })
            )
            (ok true)
        )
    )
)

(define-read-only (get-tutor (tutor-id uint))
    (map-get? tutors tutor-id)
)

(define-read-only (get-tutor-by-owner (owner principal))
    (match (map-get? tutor-by-owner owner)
        tutor-id (map-get? tutors tutor-id)
        none
    )
)

(define-read-only (get-session (session-id uint))
    (map-get? sessions session-id)
)

(define-read-only (get-dispute (dispute-id uint))
    (map-get? disputes dispute-id)
)

(define-read-only (get-user-balance (user principal))
    (default-to u0 (map-get? user-balances user))
)

(define-read-only (get-platform-fee-rate)
    (var-get platform-fee-rate)
)

(define-read-only (get-cancellation-penalty-rate)
    (var-get cancellation-penalty-rate)
)

(define-read-only (get-next-ids)
    {
        tutor-id: (var-get next-tutor-id),
        session-id: (var-get next-session-id),
        dispute-id: (var-get next-dispute-id),
    }
)
