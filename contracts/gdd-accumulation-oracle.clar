;; Heatwave-Yield-Protection: GDD Accumulation Oracle
;;
;; This contract tracks per-location cumulative Growing Degree Days (GDD)
;; and cumulative heatwave exposure (arbitrary unit, e.g., heat-hours),
;; using integer temperatures scaled by 100 (26.50 degC -> 2650).
;;
;; No cross-contract calls or traits are used. The implementation is simple
;; and self-contained.

;; -----------------------------
;; Errors
;; -----------------------------
(define-constant ERR_UNAUTHORIZED u100)
(define-constant ERR_DAY_ORDER   u101)
(define-constant ERR_BOUNDS      u102)

;; -----------------------------
;; Ownership and configuration
;; -----------------------------
(define-data-var owner principal tx-sender)

;; Temperature bounds in centi-degrees Celsius (e.g., 10.00 degC => u1000)
(define-data-var base uint u1000)
(define-data-var upper uint u3000)

;; -----------------------------
;; Storage
;; -----------------------------
(define-map gdd-totals
  { location: (buff 34) }
  { total: uint }
)

(define-map heat-totals
  { location: (buff 34) }
  { total: uint }
)

(define-map last-day
  { location: (buff 34) }
  { day: uint }
)

;; -----------------------------
;; Utilities
;; -----------------------------
(define-read-only (get-owner)
  (ok (var-get owner))
)

(define-public (transfer-ownership (new-owner principal))
  (begin
    (if (is-eq tx-sender (var-get owner))
        (begin (var-set owner new-owner) (ok true))
        (err ERR_UNAUTHORIZED)
    )
  )
)

(define-read-only (get-config)
  (ok { base: (var-get base), upper: (var-get upper) })
)

(define-public (set-config (new-base uint) (new-upper uint))
  (begin
    (if (is-eq tx-sender (var-get owner))
        (if (< new-base new-upper)
            (begin (var-set base new-base) (var-set upper new-upper) (ok true))
            (err ERR_BOUNDS)
        )
        (err ERR_UNAUTHORIZED)
    )
  )
)

;; -----------------------------
;; Internal helpers (read-only)
;; -----------------------------
(define-read-only (clamp (x uint) (lo uint) (hi uint))
  (if (> x hi) hi (if (< x lo) lo x))
)

(define-read-only (compute-day-gdd-centi (t-avg uint))
  (let ((b (var-get base)) (u (var-get upper)) (c (clamp t-avg (var-get base) (var-get upper))))
    (if (<= c b)
        u0
        (- c b)
    )
  )
)

;; -----------------------------
;; Getters
;; -----------------------------
(define-read-only (get-gdd (location (buff 34)))
  (get total (default-to {total: u0} (map-get? gdd-totals {location: location})))
)

(define-read-only (get-heat (location (buff 34)))
  (get total (default-to {total: u0} (map-get? heat-totals {location: location})))
)

(define-read-only (get-last-day (location (buff 34)))
  (match (map-get? last-day {location: location})
    entry (some (get day entry))
    none
  )
)

;; Convenience: compute daily GDD (centi-degrees) for a provided t-avg
(define-read-only (preview-day-gdd (t-avg uint))
  (ok (compute-day-gdd-centi t-avg))
)

;; -----------------------------
;; Recording daily values
;; -----------------------------
;; Records one day of temperature and heat exposure for a location.
;;
;; Parameters:
;; - location: opaque identifier (buff 34)
;; - yyyymmdd: calendar day as uint (e.g., 20250131)
;; - t-avg: average temperature in centi-degrees
;; - heat: daily heat exposure value (arbitrary unit)
;;
;; Returns: (ok gdd-delta-centi)
(define-public (record-day (location (buff 34)) (yyyymmdd uint) (t-avg uint) (heat uint))
  (let ((b (var-get base)) (u (var-get upper)))
    (if (not (< b u))
        (err ERR_BOUNDS)
        (let (
              (prev-day-opt (map-get? last-day {location: location}))
              (gdd-delta (compute-day-gdd-centi t-avg))
              (prev-gdd (get total (default-to {total: u0} (map-get? gdd-totals {location: location}))))
              (prev-heat (get total (default-to {total: u0} (map-get? heat-totals {location: location}))))
             )
          (if (is-some prev-day-opt)
(let ((prev-day (match prev-day-opt entry (get day entry) u0)))
                (if (<= yyyymmdd prev-day)
                    (err ERR_DAY_ORDER)
                    (begin
                      (map-set gdd-totals {location: location} {total: (+ prev-gdd gdd-delta)})
                      (map-set heat-totals {location: location} {total: (+ prev-heat heat)})
                      (map-set last-day {location: location} {day: yyyymmdd})
                      (ok gdd-delta)
                    )
                )
              )
              (begin
                (map-set gdd-totals {location: location} {total: gdd-delta})
                (map-set heat-totals {location: location} {total: heat})
                (map-set last-day {location: location} {day: yyyymmdd})
                (ok gdd-delta)
              )
          )
        )
    )
  )
)

;; -----------------------------
;; Maintenance
;; -----------------------------
(define-public (reset-location (location (buff 34)))
  (begin
    (if (is-eq tx-sender (var-get owner))
        (begin
          (map-delete gdd-totals {location: location})
          (map-delete heat-totals {location: location})
          (map-delete last-day {location: location})
          (ok true)
        )
        (err ERR_UNAUTHORIZED)
    )
  )
)
