;; title: Peer-to-Peer-Micro-Scholarships
;; version: 1.0.0
;; summary: A decentralized scholarship platform enabling peer-to-peer funding for students
;; description: Smart contract for managing scholarship funding, applications, and completion verification

(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u401))
(define-constant ERR_SCHOLARSHIP_NOT_FOUND (err u404))
(define-constant ERR_APPLICATION_NOT_FOUND (err u405))
(define-constant ERR_ALREADY_APPLIED (err u406))
(define-constant ERR_INSUFFICIENT_FUNDS (err u407))
(define-constant ERR_INVALID_AMOUNT (err u408))
(define-constant ERR_DEADLINE_PASSED (err u409))
(define-constant ERR_NOT_COMPLETED (err u410))
(define-constant ERR_ALREADY_COMPLETED (err u411))
(define-constant ERR_INVALID_STATUS (err u412))
(define-constant ERR_REFUND_NOT_AVAILABLE (err u413))
(define-constant ERR_MILESTONE_NOT_FOUND (err u414))
(define-constant ERR_MILESTONE_ALREADY_PAID (err u415))
(define-constant ERR_MILESTONE_INVALID_PERCENTAGE (err u416))
(define-constant ERR_MILESTONE_LIMIT_EXCEEDED (err u417))

(define-data-var next-scholarship-id uint u1)
(define-data-var next-application-id uint u1)
(define-data-var platform-fee-rate uint u250)
(define-data-var next-milestone-id uint u1)

(define-map scholarships 
  uint 
  {
    sponsor: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    amount: uint,
    deadline: uint,
    completion-deadline: uint,
    required-proof: (string-ascii 200),
    status: (string-ascii 20),
    recipient: (optional principal),
    created-at: uint
  }
)

(define-map applications 
  uint 
  {
    scholarship-id: uint,
    applicant: principal,
    statement: (string-ascii 500),
    submitted-at: uint,
    status: (string-ascii 20)
  }
)

(define-map scholarship-applications 
  { scholarship-id: uint, applicant: principal }
  uint
)

(define-map completion-proofs 
  uint 
  {
    application-id: uint,
    proof-data: (string-ascii 500),
    submitted-at: uint,
    verified: bool
  }
)

(define-map user-scholarships principal (list 50 uint))
(define-map user-applications principal (list 50 uint))

(define-map milestones
  uint
  {
    scholarship-id: uint,
    title: (string-ascii 100),
    description: (string-ascii 300),
    percentage: uint,
    proof-data: (optional (string-ascii 500)),
    paid: bool,
    paid-at: (optional uint)
  }
)

(define-map scholarship-milestones
  uint
  (list 10 uint)
)

(define-public (create-scholarship 
    (title (string-ascii 100))
    (description (string-ascii 500))
    (amount uint)
    (deadline uint)
    (completion-deadline uint)
    (required-proof (string-ascii 200))
  )
  (let 
    (
      (scholarship-id (var-get next-scholarship-id))
      (current-block stacks-block-height)
    )
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (> deadline current-block) ERR_DEADLINE_PASSED)
    (asserts! (> completion-deadline deadline) ERR_DEADLINE_PASSED)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (map-set scholarships scholarship-id {
      sponsor: tx-sender,
      title: title,
      description: description,
      amount: amount,
      deadline: deadline,
      completion-deadline: completion-deadline,
      required-proof: required-proof,
      status: "active",
      recipient: none,
      created-at: current-block
    })
    
    (let ((current-scholarships (default-to (list) (map-get? user-scholarships tx-sender))))
      (map-set user-scholarships tx-sender (unwrap! (as-max-len? (append current-scholarships scholarship-id) u50) ERR_INVALID_AMOUNT))
    )
    
    (var-set next-scholarship-id (+ scholarship-id u1))
    (ok scholarship-id)
  )
)

(define-public (apply-for-scholarship 
    (scholarship-id uint)
    (statement (string-ascii 500))
  )
  (let 
    (
      (scholarship (unwrap! (map-get? scholarships scholarship-id) ERR_SCHOLARSHIP_NOT_FOUND))
      (application-id (var-get next-application-id))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq (get status scholarship) "active") ERR_INVALID_STATUS)
    (asserts! (< current-block (get deadline scholarship)) ERR_DEADLINE_PASSED)
    (asserts! (is-none (map-get? scholarship-applications { scholarship-id: scholarship-id, applicant: tx-sender })) ERR_ALREADY_APPLIED)
    
    (map-set applications application-id {
      scholarship-id: scholarship-id,
      applicant: tx-sender,
      statement: statement,
      submitted-at: current-block,
      status: "pending"
    })
    
    (map-set scholarship-applications { scholarship-id: scholarship-id, applicant: tx-sender } application-id)
    
    (let ((current-applications (default-to (list) (map-get? user-applications tx-sender))))
      (map-set user-applications tx-sender (unwrap! (as-max-len? (append current-applications application-id) u50) ERR_INVALID_AMOUNT))
    )
    
    (var-set next-application-id (+ application-id u1))
    (ok application-id)
  )
)

(define-public (approve-application (application-id uint))
  (let 
    (
      (application (unwrap! (map-get? applications application-id) ERR_APPLICATION_NOT_FOUND))
      (scholarship-id (get scholarship-id application))
      (scholarship (unwrap! (map-get? scholarships scholarship-id) ERR_SCHOLARSHIP_NOT_FOUND))
      (applicant (get applicant application))
    )
    (asserts! (is-eq tx-sender (get sponsor scholarship)) ERR_NOT_AUTHORIZED)
    (asserts! (is-eq (get status scholarship) "active") ERR_INVALID_STATUS)
    (asserts! (is-eq (get status application) "pending") ERR_INVALID_STATUS)
    
    (map-set applications application-id (merge application { status: "approved" }))
    (map-set scholarships scholarship-id (merge scholarship { 
      status: "awarded", 
      recipient: (some applicant) 
    }))
    
    (ok true)
  )
)

(define-public (submit-completion-proof 
    (application-id uint)
    (proof-data (string-ascii 500))
  )
  (let 
    (
      (application (unwrap! (map-get? applications application-id) ERR_APPLICATION_NOT_FOUND))
      (scholarship (unwrap! (map-get? scholarships (get scholarship-id application)) ERR_SCHOLARSHIP_NOT_FOUND))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq tx-sender (get applicant application)) ERR_NOT_AUTHORIZED)
    (asserts! (is-eq (get status application) "approved") ERR_INVALID_STATUS)
    (asserts! (< current-block (get completion-deadline scholarship)) ERR_DEADLINE_PASSED)
    
    (map-set completion-proofs application-id {
      application-id: application-id,
      proof-data: proof-data,
      submitted-at: current-block,
      verified: false
    })
    
    (map-set applications application-id (merge application { status: "proof-submitted" }))
    
    (ok true)
  )
)

(define-public (verify-completion (application-id uint))
  (let 
    (
      (application (unwrap! (map-get? applications application-id) ERR_APPLICATION_NOT_FOUND))
      (scholarship-id (get scholarship-id application))
      (scholarship (unwrap! (map-get? scholarships scholarship-id) ERR_SCHOLARSHIP_NOT_FOUND))
      (proof (unwrap! (map-get? completion-proofs application-id) ERR_NOT_COMPLETED))
      (applicant (get applicant application))
      (scholarship-amount (get amount scholarship))
      (fee-amount (/ (* scholarship-amount (var-get platform-fee-rate)) u10000))
      (payout-amount (- scholarship-amount fee-amount))
    )
    (asserts! (is-eq tx-sender (get sponsor scholarship)) ERR_NOT_AUTHORIZED)
    (asserts! (is-eq (get status application) "proof-submitted") ERR_INVALID_STATUS)
    (asserts! (not (get verified proof)) ERR_ALREADY_COMPLETED)
    
    (try! (as-contract (stx-transfer? payout-amount tx-sender applicant)))
    (try! (as-contract (stx-transfer? fee-amount tx-sender CONTRACT_OWNER)))
    
    (map-set completion-proofs application-id (merge proof { verified: true }))
    (map-set applications application-id (merge application { status: "completed" }))
    (map-set scholarships scholarship-id (merge scholarship { status: "completed" }))
    
    (ok payout-amount)
  )
)

(define-public (request-refund (scholarship-id uint))
  (let 
    (
      (scholarship (unwrap! (map-get? scholarships scholarship-id) ERR_SCHOLARSHIP_NOT_FOUND))
      (current-block stacks-block-height)
      (sponsor (get sponsor scholarship))
      (amount (get amount scholarship))
    )
    (asserts! (is-eq tx-sender sponsor) ERR_NOT_AUTHORIZED)
    (asserts! (or 
      (and (is-eq (get status scholarship) "active") (>= current-block (get deadline scholarship)))
      (and (is-eq (get status scholarship) "awarded") (>= current-block (get completion-deadline scholarship)))
    ) ERR_REFUND_NOT_AVAILABLE)
    
    (try! (as-contract (stx-transfer? amount tx-sender sponsor)))
    (map-set scholarships scholarship-id (merge scholarship { status: "refunded" }))
    
    (ok amount)
  )
)

(define-public (update-platform-fee (new-fee-rate uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (asserts! (<= new-fee-rate u1000) ERR_INVALID_AMOUNT)
    (var-set platform-fee-rate new-fee-rate)
    (ok new-fee-rate)
  )
)

(define-read-only (get-scholarship (scholarship-id uint))
  (map-get? scholarships scholarship-id)
)

(define-read-only (get-application (application-id uint))
  (map-get? applications application-id)
)

(define-read-only (get-completion-proof (application-id uint))
  (map-get? completion-proofs application-id)
)

(define-read-only (get-user-scholarships (user principal))
  (default-to (list) (map-get? user-scholarships user))
)

(define-read-only (get-user-applications (user principal))
  (default-to (list) (map-get? user-applications user))
)

(define-read-only (get-platform-fee-rate)
  (var-get platform-fee-rate)
)

(define-read-only (get-next-scholarship-id)
  (var-get next-scholarship-id)
)

(define-read-only (get-next-application-id)
  (var-get next-application-id)
)

(define-read-only (get-scholarship-application (scholarship-id uint) (applicant principal))
  (map-get? scholarship-applications { scholarship-id: scholarship-id, applicant: applicant })
)

(define-read-only (calculate-payout (amount uint))
  (let ((fee-amount (/ (* amount (var-get platform-fee-rate)) u10000)))
    {
      fee: fee-amount,
      payout: (- amount fee-amount)
    }
  )
)

(define-public (create-milestone
    (scholarship-id uint)
    (title (string-ascii 100))
    (description (string-ascii 300))
    (percentage uint)
  )
  (let
    (
      (scholarship (unwrap! (map-get? scholarships scholarship-id) ERR_SCHOLARSHIP_NOT_FOUND))
      (milestone-id (var-get next-milestone-id))
      (current-milestones (default-to (list) (map-get? scholarship-milestones scholarship-id)))
    )
    (asserts! (is-eq tx-sender (get sponsor scholarship)) ERR_NOT_AUTHORIZED)
    (asserts! (is-eq (get status scholarship) "awarded") ERR_INVALID_STATUS)
    (asserts! (and (> percentage u0) (<= percentage u100)) ERR_MILESTONE_INVALID_PERCENTAGE)
    (asserts! (< (len current-milestones) u10) ERR_MILESTONE_LIMIT_EXCEEDED)

    (map-set milestones milestone-id {
      scholarship-id: scholarship-id,
      title: title,
      description: description,
      percentage: percentage,
      proof-data: none,
      paid: false,
      paid-at: none
    })

    (map-set scholarship-milestones scholarship-id
      (unwrap! (as-max-len? (append current-milestones milestone-id) u10) ERR_MILESTONE_LIMIT_EXCEEDED)
    )

    (var-set next-milestone-id (+ milestone-id u1))
    (ok milestone-id)
  )
)

(define-public (submit-milestone-proof
    (milestone-id uint)
    (proof-data (string-ascii 500))
  )
  (let
    (
      (milestone (unwrap! (map-get? milestones milestone-id) ERR_MILESTONE_NOT_FOUND))
      (scholarship-id (get scholarship-id milestone))
      (scholarship (unwrap! (map-get? scholarships scholarship-id) ERR_SCHOLARSHIP_NOT_FOUND))
      (recipient (unwrap! (get recipient scholarship) ERR_NOT_AUTHORIZED))
    )
    (asserts! (is-eq tx-sender recipient) ERR_NOT_AUTHORIZED)
    (asserts! (not (get paid milestone)) ERR_MILESTONE_ALREADY_PAID)

    (map-set milestones milestone-id (merge milestone { proof-data: (some proof-data) }))
    (ok true)
  )
)

(define-public (release-milestone-payment (milestone-id uint))
  (let
    (
      (milestone (unwrap! (map-get? milestones milestone-id) ERR_MILESTONE_NOT_FOUND))
      (scholarship-id (get scholarship-id milestone))
      (scholarship (unwrap! (map-get? scholarships scholarship-id) ERR_SCHOLARSHIP_NOT_FOUND))
      (recipient (unwrap! (get recipient scholarship) ERR_NOT_AUTHORIZED))
      (scholarship-amount (get amount scholarship))
      (milestone-amount (/ (* scholarship-amount (get percentage milestone)) u100))
      (fee-amount (/ (* milestone-amount (var-get platform-fee-rate)) u10000))
      (payout-amount (- milestone-amount fee-amount))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq tx-sender (get sponsor scholarship)) ERR_NOT_AUTHORIZED)
    (asserts! (is-some (get proof-data milestone)) ERR_NOT_COMPLETED)
    (asserts! (not (get paid milestone)) ERR_MILESTONE_ALREADY_PAID)

    (try! (as-contract (stx-transfer? payout-amount tx-sender recipient)))
    (try! (as-contract (stx-transfer? fee-amount tx-sender CONTRACT_OWNER)))

    (map-set milestones milestone-id (merge milestone {
      paid: true,
      paid-at: (some current-block)
    }))

    (ok payout-amount)
  )
)

(define-read-only (get-milestone (milestone-id uint))
  (map-get? milestones milestone-id)
)

(define-read-only (get-scholarship-milestones (scholarship-id uint))
  (default-to (list) (map-get? scholarship-milestones scholarship-id))
)

(define-read-only (get-next-milestone-id)
  (var-get next-milestone-id)
)
