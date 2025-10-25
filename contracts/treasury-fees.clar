(define-data-var owner principal tx-sender)
(define-data-var fee-bps uint u250)
(define-constant BPS_DENOMINATOR u10000)

(define-read-only (get-owner) (var-get owner))

(define-read-only (get-fee-bps) (var-get fee-bps))

(define-read-only (get-treasury-balance) 
    (let ((self (as-contract tx-sender))) 
        (stx-get-balance self)
    )
)

(define-read-only (estimate-fee (amount uint)) 
    (let (
        (bps (var-get fee-bps)) 
        (denom BPS_DENOMINATOR) 
        (fee (/ (* amount bps) denom)) 
        (net (- amount fee))
    ) 
        { fee: fee, net: net }
    )
)

(define-public (set-fee-bps (new-bps uint)) 
    (begin 
        (asserts! (is-eq tx-sender (var-get owner)) (err u100)) 
        (asserts! (<= new-bps BPS_DENOMINATOR) (err u101)) 
        (var-set fee-bps new-bps) 
        (ok new-bps)
    )
)

(define-public (withdraw-treasury (amount uint) (recipient principal)) 
    (let (
        (self (as-contract tx-sender)) 
        (o (var-get owner)) 
        (bal (stx-get-balance self))
    ) 
        (begin 
            (asserts! (is-eq tx-sender o) (err u100)) 
            (asserts! (> amount u0) (err u102)) 
            (asserts! (<= amount bal) (err u103)) 
            (try! (as-contract (stx-transfer? amount self recipient))) 
            (ok amount)
        )
    )
)

(define-public (pay-with-fee (amount uint) (recipient principal)) 
    (let (
        (bps (var-get fee-bps)) 
        (denom BPS_DENOMINATOR) 
        (fee (/ (* amount bps) denom)) 
        (net (- amount fee)) 
        (self (as-contract tx-sender))
    ) 
        (begin 
            (asserts! (> amount u0) (err u102)) 
            (try! (stx-transfer? fee tx-sender self)) 
            (if (> net u0) 
                (try! (stx-transfer? net tx-sender recipient)) 
                true
            ) 
            (ok { fee: fee, net: net })
        )
    )
)