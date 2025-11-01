;; Heatwave-Yield-Protection: Stage-Specific Triggers
;;
;; This contract manages crop phenology stages keyed by cumulative GDD and
;; evaluates heat stress triggers for a given location and stage.
;;
;; No traits or cross-contract calls; this is self-contained.

;; -----------------------------
;; Errors
;; -----------------------------
(define-constant ERR_UNAUTHORIZED u100)
(define-constant ERR_MISSING_STAGE u201)
(define-constant ERR_RANGE u202)

;; -----------------------------
;; Ownership
;; -----------------------------
(define-data-var owner principal tx-sender)

(define-read-only (get-owner)
  (ok (var-get owner))
)

(define-public (transfer-ownership (new-owner principal))
  (if (is-eq tx-sender (var-get owner))
      (begin (var-set owner new-owner) (ok true))
      (err ERR_UNAUTHORIZED)
  )
)

;; -----------------------------
;; Storage
;; -----------------------------
(define-map stages
  { location: (buff 34), id: uint }
  { name: (string-ascii 32), gdd-start: uint, gdd-end: uint, heat-threshold: uint }
)

(define-map current-gdd
  { location: (buff 34) }
  { total: uint }
)

(define-map heat-events
  { location: (buff 34), id: uint }
  { count: uint }
)

;; -----------------------------
;; Stage management
;; -----------------------------
(define-public (upsert-stage
    (location (buff 34))
    (id uint)
    (name (string-ascii 32))
    (gdd-start uint)
    (gdd-end uint)
    (heat-threshold uint)
  )
  (if (is-eq tx-sender (var-get owner))
      (if (< gdd-start gdd-end)
          (begin
            (map-set stages {location: location, id: id}
              { name: name, gdd-start: gdd-start, gdd-end: gdd-end, heat-threshold: heat-threshold })
            (ok true)
          )
          (err ERR_RANGE)
      )
      (err ERR_UNAUTHORIZED)
  )
)

(define-public (remove-stage (location (buff 34)) (id uint))
  (if (is-eq tx-sender (var-get owner))
      (begin (map-delete stages {location: location, id: id}) (ok true))
      (err ERR_UNAUTHORIZED)
  )
)

;; -----------------------------
;; GDD bookkeeping (self-contained; mirror from oracle off-chain)
;; -----------------------------
(define-public (set-current-gdd (location (buff 34)) (total uint))
  (if (is-eq tx-sender (var-get owner))
      (begin (map-set current-gdd {location: location} {total: total}) (ok true))
      (err ERR_UNAUTHORIZED)
  )
)

(define-read-only (get-current-gdd (location (buff 34)))
  (get total (default-to {total: u0} (map-get? current-gdd {location: location})))
)

;; -----------------------------
;; Trigger evaluation
;; -----------------------------
(define-read-only (is-sensitive (location (buff 34)) (id uint))
  (let ((gdd (get total (default-to {total: u0} (map-get? current-gdd {location: location})))) )
(match (map-get? stages {location: location, id: id})
      st (let ((a (get gdd-start st)) (b (get gdd-end st)))
           (and (>= gdd a) (<= gdd b))
         )
      false
    )
  )
)

(define-read-only (compute-sensitivity (gdd uint) (a uint) (b uint))
  (and (>= gdd a) (<= gdd b))
)

(define-read-only (get-stage (location (buff 34)) (id uint))
  (map-get? stages {location: location, id: id})
)

(define-read-only (get-heat-events (location (buff 34)) (id uint))
  (get count (default-to {count: u0} (map-get? heat-events {location: location, id: id})))
)

(define-public (record-heat-event (location (buff 34)) (id uint) (heat-intensity uint))
  (let ((stage-opt (map-get? stages {location: location, id: id})))
(match stage-opt
      st (let ((gdd (get total (default-to {total: u0} (map-get? current-gdd {location: location}))))
               (a (get gdd-start st))
               (b (get gdd-end st))
               (th (get heat-threshold st))
          )
           (if (and (>= gdd a) (<= gdd b) (>= heat-intensity th))
               (let ((prev (get count (default-to {count: u0} (map-get? heat-events {location: location, id: id})))))
                 (begin
                   (map-set heat-events {location: location, id: id} {count: (+ prev u1)})
                   (ok true)
                 )
               )
               (ok false)
           )
         )
      (err ERR_MISSING_STAGE)
    )
  )
)

;; -----------------------------
;; Convenience getters
;; -----------------------------
(define-read-only (list-stage-threshold (location (buff 34)) (id uint))
  (match (map-get? stages {location: location, id: id})
    st (some (get heat-threshold st))
    none
  )
)
