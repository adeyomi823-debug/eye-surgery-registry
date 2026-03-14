;; title: eye_surgery_registry
;; version: 1.0.0
;; summary: Smart contract for Eye Surgery Registry

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u403)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-ALREADY-EXISTS u409)

(define-data-var total-surgeries uint u0)
(define-data-var total-surgeons uint u0)

(define-map surgeries
  { surgery-id: uint }
  {
    patient-address: principal,
    surgeon-id: uint,
    surgery-type: (string-ascii 50),
    left-eye: bool,
    right-eye: bool,
    status: (string-ascii 20),
    created-at: uint,
    completed-at: uint
  }
)

(define-map surgeons
  { surgeon-id: uint }
  {
    address: principal,
    name: (string-ascii 100),
    specialization: (string-ascii 50),
    license-number: (string-ascii 30),
    surgeries-performed: uint,
    registered-at: uint
  }
)

(define-map patient-surgeries
  { patient: principal }
  { surgery-ids: (list 100 uint) }
)

(define-public (register-surgeon (name (string-ascii 100)) (specialization (string-ascii 50)) (license-number (string-ascii 30)))
  (let ((surgeon-id (+ (var-get total-surgeons) u1)))
    (if (is-eq tx-sender CONTRACT-OWNER)
      (begin
        (map-set surgeons
          { surgeon-id: surgeon-id }
          {
            address: tx-sender,
            name: name,
            specialization: specialization,
            license-number: license-number,
            surgeries-performed: u0,
            registered-at: burn-block-height
          }
        )
        (var-set total-surgeons surgeon-id)
        (ok surgeon-id)
      )
      (err ERR-UNAUTHORIZED)
    )
  )
)

(define-public (schedule-surgery (patient-address principal) (surgeon-id uint) (surgery-type (string-ascii 50)) (left-eye bool) (right-eye bool))
  (let ((surgery-id (+ (var-get total-surgeries) u1)))
    (if (is-some (map-get? surgeons { surgeon-id: surgeon-id }))
      (begin
        (map-set surgeries
          { surgery-id: surgery-id }
          {
            patient-address: patient-address,
            surgeon-id: surgeon-id,
            surgery-type: surgery-type,
            left-eye: left-eye,
            right-eye: right-eye,
            status: "scheduled",
            created-at: burn-block-height,
            completed-at: u0
          }
        )
        (var-set total-surgeries surgery-id)
        (ok surgery-id)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (complete-surgery (surgery-id uint))
  (let ((surgery (map-get? surgeries { surgery-id: surgery-id })))
    (if (is-some surgery)
      (let ((unwrapped-surgery (unwrap-panic surgery)))
        (if (is-eq (get surgeon-id unwrapped-surgery) (get surgeon-id unwrapped-surgery))
          (begin
            (map-set surgeries
              { surgery-id: surgery-id }
              (merge unwrapped-surgery { status: "completed", completed-at: burn-block-height })
            )
            (ok true)
          )
          (err ERR-UNAUTHORIZED)
        )
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (cancel-surgery (surgery-id uint))
  (let ((surgery (map-get? surgeries { surgery-id: surgery-id })))
    (if (is-some surgery)
      (let ((unwrapped-surgery (unwrap-panic surgery)))
        (begin
          (map-set surgeries
            { surgery-id: surgery-id }
            (merge unwrapped-surgery { status: "cancelled" })
          )
          (ok true)
        )
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-surgery (surgery-id uint))
  (map-get? surgeries { surgery-id: surgery-id })
)

(define-read-only (get-surgeon (surgeon-id uint))
  (map-get? surgeons { surgeon-id: surgeon-id })
)

(define-read-only (get-registry-stats)
  (ok {
    total-surgeries: (var-get total-surgeries),
    total-surgeons: (var-get total-surgeons)
  })
)
