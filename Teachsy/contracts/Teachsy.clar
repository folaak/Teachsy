;; Teachsy Smart Contract
;; A contract for managing tutoring session payments between students and tutors

;; Constants
(define-constant platform-owner tx-sender)
(define-constant err-owner-access-only (err u300))
(define-constant err-tutor-not-registered (err u301))
(define-constant err-permission-denied (err u302))
(define-constant err-invalid-fee (err u303))
(define-constant err-wallet-insufficient (err u304))
(define-constant err-record-exists (err u305))
(define-constant err-session-duration-invalid (err u306))
(define-constant err-payment-error (err u307))

;; Data Variables
(define-data-var system-enabled bool true)

;; Data Maps
(define-map tutors
    { tutor: principal }
    {
        student: principal,
        session-fee: uint,
        total-sessions-taught: uint,
        total-income-earned: uint,
        last-payment-timestamp: uint,
        teaching-status: bool
    }
)

(define-map tutoring-sessions
    { tutor: principal, lesson-id: uint }
    {
        session-start: uint,
        session-finish: uint,
        teaching-duration: uint,
        fee-amount: uint,
        payment-processed: bool
    }
)

(define-map student-accounts
    { student: principal }
    { account-balance: uint }
)

(define-map tutor-lesson-counter
    { tutor: principal }
    { lesson-number: uint }
)

;; Private Functions
(define-private (get-lesson-number (tutor principal))
    (default-to u0 (get lesson-number (map-get? tutor-lesson-counter { tutor: tutor })))
)

(define-private (advance-lesson-counter (tutor principal))
    (let ((current-number (get-lesson-number tutor)))
        (map-set tutor-lesson-counter 
            { tutor: tutor } 
            { lesson-number: (+ current-number u1) }
        )
        (+ current-number u1)
    )
)

;; Read-only Functions
(define-read-only (get-tutor-details (tutor principal))
    (map-get? tutors { tutor: tutor })
)

(define-read-only (get-session-record (tutor principal) (lesson-id uint))
    (map-get? tutoring-sessions { tutor: tutor, lesson-id: lesson-id })
)

(define-read-only (get-student-balance (student principal))
    (default-to u0 (get account-balance (map-get? student-accounts { student: student })))
)

(define-read-only (is-system-enabled)
    (var-get system-enabled)
)

(define-read-only (calculate-session-cost (session-fee uint) (teaching-duration uint))
    (* session-fee teaching-duration)
)

;; Public Functions

;; Enroll a new tutor
(define-public (enroll-tutor (tutor principal) (session-fee uint))
    (let ((student tx-sender))
        (asserts! (var-get system-enabled) err-tutor-not-registered)
        (asserts! (> session-fee u0) err-invalid-fee)
        (asserts! (is-none (map-get? tutors { tutor: tutor })) err-record-exists)
        
        (map-set tutors
            { tutor: tutor }
            {
                student: student,
                session-fee: session-fee,
                total-sessions-taught: u0,
                total-income-earned: u0,
                last-payment-timestamp: stacks-block-height,
                teaching-status: true
            }
        )
        (ok true)
    )
)

;; Modify tutor session fee (student only)
(define-public (modify-session-fee (tutor principal) (revised-fee uint))
    (let ((tutor-info (unwrap! (map-get? tutors { tutor: tutor }) err-tutor-not-registered)))
        (asserts! (var-get system-enabled) err-tutor-not-registered)
        (asserts! (is-eq tx-sender (get student tutor-info)) err-permission-denied)
        (asserts! (> revised-fee u0) err-invalid-fee)
        
        (map-set tutors
            { tutor: tutor }
            (merge tutor-info { session-fee: revised-fee })
        )
        (ok true)
    )
)

;; Record tutoring session hours
(define-public (record-session-hours (teaching-duration uint))
    (let (
        (tutor tx-sender)
        (tutor-info (unwrap! (map-get? tutors { tutor: tutor }) err-tutor-not-registered))
        (lesson-id (advance-lesson-counter tutor))
        (fee-amount (calculate-session-cost (get session-fee tutor-info) teaching-duration))
    )
        (asserts! (var-get system-enabled) err-tutor-not-registered)
        (asserts! (get teaching-status tutor-info) err-permission-denied)
        (asserts! (> teaching-duration u0) err-session-duration-invalid)
        
        ;; Create session record
        (map-set tutoring-sessions
            { tutor: tutor, lesson-id: lesson-id }
            {
                session-start: stacks-block-height,
                session-finish: stacks-block-height,
                teaching-duration: teaching-duration,
                fee-amount: fee-amount,
                payment-processed: false
            }
        )
        
        ;; Update tutor session count
        (map-set tutors
            { tutor: tutor }
            (merge tutor-info {
                total-sessions-taught: (+ (get total-sessions-taught tutor-info) teaching-duration)
            })
        )
        
        (ok lesson-id)
    )
)

;; Fund student account
(define-public (fund-student-account (amount uint))
    (let ((student tx-sender))
        (asserts! (var-get system-enabled) err-tutor-not-registered)
        (asserts! (> amount u0) err-invalid-fee)
        
        ;; Transfer STX to contract
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        
        ;; Update student balance
        (let ((current-balance (get-student-balance student)))
            (map-set student-accounts
                { student: student }
                { account-balance: (+ current-balance amount) }
            )
        )
        (ok true)
    )
)

;; Compensate tutor for specific session
(define-public (compensate-tutor (tutor principal) (lesson-id uint))
    (let (
        (student tx-sender)
        (tutor-info (unwrap! (map-get? tutors { tutor: tutor }) err-tutor-not-registered))
        (session-record (unwrap! (map-get? tutoring-sessions { tutor: tutor, lesson-id: lesson-id }) err-tutor-not-registered))
        (student-balance (get-student-balance student))
        (compensation-amount (get fee-amount session-record))
    )
        (asserts! (var-get system-enabled) err-tutor-not-registered)
        (asserts! (is-eq student (get student tutor-info)) err-permission-denied)
        (asserts! (not (get payment-processed session-record)) err-record-exists)
        (asserts! (>= student-balance compensation-amount) err-wallet-insufficient)
        
        ;; Transfer payment to tutor
        (try! (as-contract (stx-transfer? compensation-amount tx-sender tutor)))
        
        ;; Update student balance
        (map-set student-accounts
            { student: student }
            { account-balance: (- student-balance compensation-amount) }
        )
        
        ;; Mark session as paid
        (map-set tutoring-sessions
            { tutor: tutor, lesson-id: lesson-id }
            (merge session-record { payment-processed: true })
        )
        
        ;; Update tutor earnings
        (map-set tutors
            { tutor: tutor }
            (merge tutor-info {
                total-income-earned: (+ (get total-income-earned tutor-info) compensation-amount),
                last-payment-timestamp: stacks-block-height
            })
        )
        
        (ok true)
    )
)

;; Pause tutor (student only)
(define-public (pause-tutor (tutor principal))
    (let ((tutor-info (unwrap! (map-get? tutors { tutor: tutor }) err-tutor-not-registered)))
        (asserts! (var-get system-enabled) err-tutor-not-registered)
        (asserts! (is-eq tx-sender (get student tutor-info)) err-permission-denied)
        
        (map-set tutors
            { tutor: tutor }
            (merge tutor-info { teaching-status: false })
        )
        (ok true)
    )
)

;; Resume tutor (student only)
(define-public (resume-tutor (tutor principal))
    (let ((tutor-info (unwrap! (map-get? tutors { tutor: tutor }) err-tutor-not-registered)))
        (asserts! (var-get system-enabled) err-tutor-not-registered)
        (asserts! (is-eq tx-sender (get student tutor-info)) err-permission-denied)
        
        (map-set tutors
            { tutor: tutor }
            (merge tutor-info { teaching-status: true })
        )
        (ok true)
    )
)

;; Withdraw student funds (student only)
(define-public (withdraw-student-funds (amount uint))
    (let (
        (student tx-sender)
        (available-balance (get-student-balance student))
    )
        (asserts! (var-get system-enabled) err-tutor-not-registered)
        (asserts! (> amount u0) err-invalid-fee)
        (asserts! (>= available-balance amount) err-wallet-insufficient)
        
        ;; Transfer STX back to student
        (try! (as-contract (stx-transfer? amount tx-sender student)))
        
        ;; Update balance
        (map-set student-accounts
            { student: student }
            { account-balance: (- available-balance amount) }
        )
        (ok true)
    )
)

;; Emergency functions (platform owner only)
(define-public (disable-system)
    (begin
        (asserts! (is-eq tx-sender platform-owner) err-owner-access-only)
        (var-set system-enabled false)
        (ok true)
    )
)

(define-public (enable-system)
    (begin
        (asserts! (is-eq tx-sender platform-owner) err-owner-access-only)
        (var-set system-enabled true)
        (ok true)
    )
)