;; ExamNet - Blockchain Exam Verification System
;; A decentralized system for validating and storing exam results on-chain

;; Constants for error handling
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-SCORE (err u103))
(define-constant ERR-EXAM-EXPIRED (err u104))
(define-constant ERR-NOT-ENROLLED (err u105))
(define-constant ERR-RESULT-EXISTS (err u106))
(define-constant ERR-INVALID-TIME (err u107))
(define-constant ERR-CERTIFICATE-EXISTS (err u108))

;; Contract owner for administrative functions
(define-constant CONTRACT-OWNER tx-sender)

;; Data structures for institutions
(define-map institutions 
  { institution-id: principal }
  {
    name: (string-ascii 100),
    authorized: bool,
    created-at: uint,
    admin: principal
  }
)

;; Data structures for exams
(define-map exams
  { exam-id: (string-ascii 50) }
  {
    title: (string-ascii 200),
    institution: principal,
    max-score: uint,
    passing-score: uint,
    time-limit: uint,
    created-at: uint,
    exam-date: uint,
    is-active: bool
  }
)

;; Student enrollments in exams
(define-map enrollments
  { exam-id: (string-ascii 50), student: principal }
  {
    enrolled-at: uint,
    enrollment-status: (string-ascii 20),
    payment-confirmed: bool
  }
)

;; Exam results storage
(define-map exam-results
  { exam-id: (string-ascii 50), student: principal }
  {
    score: uint,
    max-score: uint,
    percentage: uint,
    passed: bool,
    submitted-at: uint,
    instructor: principal,
    verified: bool
  }
)

;; Digital certificates
(define-map certificates
  { certificate-id: (string-ascii 100) }
  {
    exam-id: (string-ascii 50),
    student: principal,
    institution: principal,
    score: uint,
    percentage: uint,
    issued-at: uint,
    certificate-hash: (buff 32),
    is-valid: bool
  }
)

;; Authorized instructors per institution
(define-map instructors
  { institution: principal, instructor: principal }
  {
    authorized: bool,
    added-at: uint,
    permissions: (list 10 (string-ascii 20))
  }
)

;; Global counters
(define-data-var total-institutions uint u0)
(define-data-var total-exams uint u0)
(define-data-var total-students uint u0)
(define-data-var total-certificates uint u0)

;; Institution registration function
(define-public (register-institution (name (string-ascii 100)) (admin principal))
  (let (
    (institution-exists (map-get? institutions { institution-id: admin }))
  )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (is-none institution-exists) ERR-ALREADY-EXISTS)
    
    (map-set institutions
      { institution-id: admin }
      {
        name: name,
        authorized: true,
        created-at: stacks-block-height,
        admin: admin
      }
    )
    
    (var-set total-institutions (+ (var-get total-institutions) u1))
    (ok true)
  )
)

;; Create new exam
(define-public (create-exam (exam-id (string-ascii 50)) 
                           (title (string-ascii 200))
                           (max-score uint)
                           (passing-score uint)
                           (time-limit uint)
                           (exam-date uint))
  (let (
    (institution-data (map-get? institutions { institution-id: tx-sender }))
    (exam-exists (map-get? exams { exam-id: exam-id }))
  )
    (asserts! (is-some institution-data) ERR-UNAUTHORIZED)
    (asserts! (get authorized (unwrap! institution-data ERR-NOT-FOUND)) ERR-UNAUTHORIZED)
    (asserts! (is-none exam-exists) ERR-ALREADY-EXISTS)
    (asserts! (> max-score u0) ERR-INVALID-SCORE)
    (asserts! (<= passing-score max-score) ERR-INVALID-SCORE)
    (asserts! (> exam-date stacks-block-height) ERR-INVALID-TIME)
    
    (map-set exams
      { exam-id: exam-id }
      {
        title: title,
        institution: tx-sender,
        max-score: max-score,
        passing-score: passing-score,
        time-limit: time-limit,
        created-at: stacks-block-height,
        exam-date: exam-date,
        is-active: true
      }
    )
    
    (var-set total-exams (+ (var-get total-exams) u1))
    (ok true)
  )
)

;; Enroll student in exam
(define-public (enroll-student (exam-id (string-ascii 50)))
  (let (
    (exam-data (map-get? exams { exam-id: exam-id }))
    (enrollment-exists (map-get? enrollments { exam-id: exam-id, student: tx-sender }))
  )
    (asserts! (is-some exam-data) ERR-NOT-FOUND)
    (asserts! (get is-active (unwrap! exam-data ERR-NOT-FOUND)) ERR-EXAM-EXPIRED)
    (asserts! (is-none enrollment-exists) ERR-ALREADY-EXISTS)
    (asserts! (> (get exam-date (unwrap! exam-data ERR-NOT-FOUND)) stacks-block-height) ERR-EXAM-EXPIRED)
    
    (map-set enrollments
      { exam-id: exam-id, student: tx-sender }
      {
        enrolled-at: stacks-block-height,
        enrollment-status: "enrolled",
        payment-confirmed: true
      }
    )
    
    (ok true)
  )
)

;; Add authorized instructor to institution
(define-public (add-instructor (instructor principal) (permissions (list 10 (string-ascii 20))))
  (let (
    (institution-data (map-get? institutions { institution-id: tx-sender }))
  )
    (asserts! (is-some institution-data) ERR-UNAUTHORIZED)
    (asserts! (get authorized (unwrap! institution-data ERR-NOT-FOUND)) ERR-UNAUTHORIZED)
    
    (map-set instructors
      { institution: tx-sender, instructor: instructor }
      {
        authorized: true,
        added-at: stacks-block-height,
        permissions: permissions
      }
    )
    
    (ok true)
  )
)

;; Submit exam result
(define-public (submit-result (exam-id (string-ascii 50))
                             (student principal)
                             (score uint))
  (let (
    (exam-data (map-get? exams { exam-id: exam-id }))
    (enrollment-data (map-get? enrollments { exam-id: exam-id, student: student }))
    (result-exists (map-get? exam-results { exam-id: exam-id, student: student }))
    (instructor-auth (map-get? instructors { institution: (get institution (unwrap! exam-data ERR-NOT-FOUND)), instructor: tx-sender }))
  )
    (asserts! (is-some exam-data) ERR-NOT-FOUND)
    (asserts! (is-some enrollment-data) ERR-NOT-ENROLLED)
    (asserts! (is-none result-exists) ERR-RESULT-EXISTS)
    (asserts! (or (is-eq tx-sender (get institution (unwrap! exam-data ERR-NOT-FOUND)))
                  (and (is-some instructor-auth) (get authorized (unwrap! instructor-auth ERR-UNAUTHORIZED)))) ERR-UNAUTHORIZED)
    (asserts! (<= score (get max-score (unwrap! exam-data ERR-NOT-FOUND))) ERR-INVALID-SCORE)
    
    (let (
      (exam-info (unwrap! exam-data ERR-NOT-FOUND))
      (percentage (/ (* score u100) (get max-score exam-info)))
      (passed (>= score (get passing-score exam-info)))
    )
      (map-set exam-results
        { exam-id: exam-id, student: student }
        {
          score: score,
          max-score: (get max-score exam-info),
          percentage: percentage,
          passed: passed,
          submitted-at: stacks-block-height,
          instructor: tx-sender,
          verified: true
        }
      )
      
      (ok { score: score, percentage: percentage, passed: passed })
    )
  )
)

;; Issue digital certificate
(define-public (issue-certificate (exam-id (string-ascii 50)) (student principal))
  (let (
    (result-data (map-get? exam-results { exam-id: exam-id, student: student }))
    (exam-data (map-get? exams { exam-id: exam-id }))
    (certificate-id (concat exam-id "-CERT"))
    (cert-exists (map-get? certificates { certificate-id: certificate-id }))
  )
    (asserts! (is-some result-data) ERR-NOT-FOUND)
    (asserts! (is-some exam-data) ERR-NOT-FOUND)
    (asserts! (get passed (unwrap! result-data ERR-NOT-FOUND)) ERR-INVALID-SCORE)
    (asserts! (is-none cert-exists) ERR-CERTIFICATE-EXISTS)
    (asserts! (or (is-eq tx-sender (get institution (unwrap! exam-data ERR-NOT-FOUND)))
                  (is-eq tx-sender student)) ERR-UNAUTHORIZED)
    
    (let (
      (result-info (unwrap! result-data ERR-NOT-FOUND))
      (exam-info (unwrap! exam-data ERR-NOT-FOUND))
      (cert-hash (sha256 (concat (unwrap-panic (to-consensus-buff? exam-id)) 
                                (concat (unwrap-panic (to-consensus-buff? student))
                                       (unwrap-panic (to-consensus-buff? stacks-block-height))))))
    )
      (map-set certificates
        { certificate-id: certificate-id }
        {
          exam-id: exam-id,
          student: student,
          institution: (get institution exam-info),
          score: (get score result-info),
          percentage: (get percentage result-info),
          issued-at: stacks-block-height,
          certificate-hash: cert-hash,
          is-valid: true
        }
      )
      
      (var-set total-certificates (+ (var-get total-certificates) u1))
      (ok certificate-id)
    )
  )
)

;; Get exam result
(define-read-only (get-result (exam-id (string-ascii 50)) (student principal))
  (map-get? exam-results { exam-id: exam-id, student: student })
)

;; Get exam details
(define-read-only (get-exam-details (exam-id (string-ascii 50)))
  (map-get? exams { exam-id: exam-id })
)

;; Get student enrollment
(define-read-only (get-student-enrollment (exam-id (string-ascii 50)) (student principal))
  (map-get? enrollments { exam-id: exam-id, student: student })
)

;; Get institution info
(define-read-only (get-institution-info (institution-id principal))
  (map-get? institutions { institution-id: institution-id })
)

;; Verify certificate
(define-read-only (verify-certificate (certificate-id (string-ascii 100)))
  (map-get? certificates { certificate-id: certificate-id })
)

;; Check if instructor is authorized
(define-read-only (is-authorized-instructor (institution principal) (instructor principal))
  (match (map-get? instructors { institution: institution, instructor: instructor })
    instructor-data (get authorized instructor-data)
    false
  )
)

;; Get total statistics
(define-read-only (get-stats)
  {
    total-institutions: (var-get total-institutions),
    total-exams: (var-get total-exams),
    total-students: (var-get total-students),
    total-certificates: (var-get total-certificates),
    current-block: stacks-block-height
  }
)

;; Update exam status (activate/deactivate)
(define-public (update-exam-status (exam-id (string-ascii 50)) (is-active bool))
  (let (
    (exam-data (map-get? exams { exam-id: exam-id }))
  )
    (asserts! (is-some exam-data) ERR-NOT-FOUND)
    (asserts! (is-eq tx-sender (get institution (unwrap! exam-data ERR-NOT-FOUND))) ERR-UNAUTHORIZED)
    
    (map-set exams
      { exam-id: exam-id }
      (merge (unwrap! exam-data ERR-NOT-FOUND) { is-active: is-active })
    )
    
    (ok true)
  )
)

;; Revoke certificate (for fraud cases)
(define-public (revoke-certificate (certificate-id (string-ascii 100)))
  (let (
    (cert-data (map-get? certificates { certificate-id: certificate-id }))
  )
    (asserts! (is-some cert-data) ERR-NOT-FOUND)
    (asserts! (or (is-eq tx-sender CONTRACT-OWNER)
                  (is-eq tx-sender (get institution (unwrap! cert-data ERR-NOT-FOUND)))) ERR-UNAUTHORIZED)
    
    (map-set certificates
      { certificate-id: certificate-id }
      (merge (unwrap! cert-data ERR-NOT-FOUND) { is-valid: false })
    )
    
    (ok true)
  )
)

;; Get all results for a student
(define-read-only (get-student-results (student principal) (exam-id (string-ascii 50)))
  (map-get? exam-results { exam-id: exam-id, student: student })
)

;; Emergency function to pause contract (only owner)
(define-data-var contract-paused bool false)

(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (var-set contract-paused true)
    (ok true)
  )
)

(define-public (unpause-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (var-set contract-paused false)
    (ok true)
  )
)

(define-read-only (is-contract-paused)
  (var-get contract-paused)
)

;; title: exam-verification
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

