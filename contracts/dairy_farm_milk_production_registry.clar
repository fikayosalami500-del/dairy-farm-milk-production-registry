;; title: dairy_farm_milk_production_registry
;; version: 1.0.0
;; summary: Smart contract for Dairy Farm Milk Production Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-AMOUNT u400)
(define-constant ERR-FARM-EXISTS u409)

(define-data-var total-farms uint u0)
(define-data-var contract-owner principal tx-sender)

(define-map farms
  { farm-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    location: (string-ascii 200),
    established-block: uint,
    is-active: bool
  }
)

(define-map daily-production
  { farm-id: uint, production-date: uint }
  {
    liters-produced: uint,
    quality-grade: (string-ascii 10),
    recorded-block: uint,
    recorded-by: principal
  }
)

(define-map farm-inventory
  { farm-id: uint }
  {
    total-liters: uint,
    last-updated: uint,
    storage-capacity: uint
  }
)

(define-public (register-farm (name (string-ascii 100)) (location (string-ascii 200)) (capacity uint))
  (let ((farm-id (+ (var-get total-farms) u1)))
    (if (> capacity u0)
      (begin
        (map-set farms
          { farm-id: farm-id }
          {
            owner: tx-sender,
            name: name,
            location: location,
            established-block: burn-block-height,
            is-active: true
          }
        )
        (map-set farm-inventory
          { farm-id: farm-id }
          {
            total-liters: u0,
            last-updated: burn-block-height,
            storage-capacity: capacity
          }
        )
        (var-set total-farms farm-id)
        (ok farm-id)
      )
      (err ERR-INVALID-AMOUNT)
    )
  )
)

(define-public (record-daily-production (farm-id uint) (liters uint) (grade (string-ascii 10)))
  (let ((farm (map-get? farms { farm-id: farm-id })))
    (if (is-some farm)
      (if (is-eq tx-sender (get owner (unwrap! farm (err ERR-NOT-FOUND))))
        (if (> liters u0)
          (begin
            (map-set daily-production
              { farm-id: farm-id, production-date: burn-block-height }
              {
                liters-produced: liters,
                quality-grade: grade,
                recorded-block: burn-block-height,
                recorded-by: tx-sender
              }
            )
            (ok true)
          )
          (err ERR-INVALID-AMOUNT)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (update-farm-inventory (farm-id uint) (total-liters uint))
  (let ((farm (map-get? farms { farm-id: farm-id }))
        (inventory (map-get? farm-inventory { farm-id: farm-id })))
    (if (and (is-some farm) (is-some inventory))
      (if (is-eq tx-sender (get owner (unwrap! farm (err ERR-NOT-FOUND))))
        (if (<= total-liters (get storage-capacity (unwrap! inventory (err ERR-NOT-FOUND))))
          (begin
            (map-set farm-inventory
              { farm-id: farm-id }
              {
                total-liters: total-liters,
                last-updated: burn-block-height,
                storage-capacity: (get storage-capacity (unwrap! inventory (err ERR-NOT-FOUND)))
              }
            )
            (ok true)
          )
          (err ERR-INVALID-AMOUNT)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (deactivate-farm (farm-id uint))
  (let ((farm (map-get? farms { farm-id: farm-id })))
    (if (is-some farm)
      (if (is-eq tx-sender (get owner (unwrap! farm (err ERR-NOT-FOUND))))
        (begin
          (map-set farms
            { farm-id: farm-id }
            (merge (unwrap! farm (err ERR-NOT-FOUND)) { is-active: false })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-farm-info (farm-id uint))
  (map-get? farms { farm-id: farm-id })
)

(define-read-only (get-farm-inventory (farm-id uint))
  (map-get? farm-inventory { farm-id: farm-id })
)

(define-read-only (get-production-record (farm-id uint) (date uint))
  (map-get? daily-production { farm-id: farm-id, production-date: date })
)
