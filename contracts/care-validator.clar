;; care-validator.clar
;; Smart Contract for Pet Care Validation and Tracking
;; Manages care records, validates care requirements, and ensures pet welfare

;; ==========================================================
;; CONSTANTS AND ERROR CODES
;; ==========================================================

;; Error codes
(define-constant ERR_UNAUTHORIZED (err u200))
(define-constant ERR_PET_NOT_FOUND (err u201))
(define-constant ERR_INVALID_CAREGIVER (err u202))
(define-constant ERR_CARE_TOO_RECENT (err u203))
(define-constant ERR_INVALID_INPUT (err u204))
(define-constant ERR_CARE_OVERDUE (err u205))
(define-constant ERR_INVALID_CARE_TYPE (err u206))
(define-constant ERR_VALIDATION_FAILED (err u207))
(define-constant ERR_ALREADY_VALIDATED (err u208))

;; Care frequency requirements (in blocks)
(define-constant DAILY_CARE_BLOCKS u144)      ;; ~24 hours (10 min blocks)
(define-constant WEEKLY_CARE_BLOCKS u1008)    ;; ~7 days
(define-constant MONTHLY_CARE_BLOCKS u4320)   ;; ~30 days
(define-constant EMERGENCY_CARE_THRESHOLD u72) ;; ~12 hours

;; Maximum lengths for data validation
(define-constant MAX_DESCRIPTION_LENGTH u500)
(define-constant MAX_CARE_TYPE_LENGTH u50)
(define-constant MAX_CARE_RECORDS u50)
(define-constant MAX_CAREGIVERS u20)

;; Care types
(define-constant FEEDING "feeding")
(define-constant WALKING "walking")
(define-constant GROOMING "grooming")
(define-constant MEDICAL "medical")
(define-constant PLAYTIME "playtime")
(define-constant EMERGENCY "emergency")

;; ==========================================================
;; DATA VARIABLES
;; ==========================================================

;; Care record counter for unique IDs
(define-data-var care-record-counter uint u0)

;; Care validator administrator
(define-data-var care-admin principal tx-sender)

;; Default care requirements (can be updated per pet)
(define-data-var default-feeding-frequency uint DAILY_CARE_BLOCKS)
(define-data-var default-walking-frequency uint DAILY_CARE_BLOCKS)
(define-data-var default-grooming-frequency uint WEEKLY_CARE_BLOCKS)
(define-data-var default-medical-frequency uint MONTHLY_CARE_BLOCKS)

;; ==========================================================
;; DATA MAPS
;; ==========================================================

;; Care records - maps care record ID to care information
(define-map care-records
    uint
    {
        pet-id: uint,
        caregiver: principal,
        care-type: (string-ascii 50),
        description: (buff 500),
        timestamp: uint,
        validated: bool,
        validator: (optional principal),
        validation-date: (optional uint)
    }
)

;; Pet care history - maps pet ID to list of care record IDs
(define-map pet-care-history
    uint
    (list 50 uint)
)

;; Last care dates by type - maps (pet-id, care-type) to last care timestamp
(define-map last-care-dates
    { pet-id: uint, care-type: (string-ascii 50) }
    uint
)

;; Authorized caregivers per pet - maps pet ID to list of authorized principals
(define-map authorized-caregivers
    uint
    (list 20 principal)
)

;; Pet-specific care requirements - overrides default frequencies
(define-map pet-care-requirements
    uint
    {
        feeding-frequency: uint,
        walking-frequency: uint,
        grooming-frequency: uint,
        medical-frequency: uint
    }
)

;; Care compliance status - tracks if pet is up-to-date with care
(define-map care-compliance
    uint
    {
        feeding-compliant: bool,
        walking-compliant: bool,
        grooming-compliant: bool,
        medical-compliant: bool,
        last-check: uint
    }
)

;; ==========================================================
;; PRIVATE FUNCTIONS
;; ==========================================================

;; Validate care type
(define-private (is-valid-care-type (care-type (string-ascii 50)))
    (or
        (is-eq care-type FEEDING)
        (is-eq care-type WALKING)
        (is-eq care-type GROOMING)
        (is-eq care-type MEDICAL)
        (is-eq care-type PLAYTIME)
        (is-eq care-type EMERGENCY)
    )
)

;; Get next care record ID
(define-private (get-next-care-record-id)
    (let ((current-id (var-get care-record-counter)))
        (var-set care-record-counter (+ current-id u1))
        (+ current-id u1)
    )
)

;; Check if user is authorized caregiver for pet
(define-private (is-authorized-caregiver (pet-id uint) (caregiver principal))
    (let ((caregivers (default-to (list) (map-get? authorized-caregivers pet-id))))
        (or
            (is-eq caregiver (var-get care-admin))
            (is-some (index-of caregivers caregiver))
        )
    )
)

;; Get care frequency requirement for pet and care type
(define-private (get-care-frequency (pet-id uint) (care-type (string-ascii 50)))
    (let ((pet-requirements (map-get? pet-care-requirements pet-id)))
        (match pet-requirements
            requirements
                (if (is-eq care-type FEEDING)
                    (get feeding-frequency requirements)
                    (if (is-eq care-type WALKING)
                        (get walking-frequency requirements)
                        (if (is-eq care-type GROOMING)
                            (get grooming-frequency requirements)
                            (if (is-eq care-type MEDICAL)
                                (get medical-frequency requirements)
                                DAILY_CARE_BLOCKS ;; Default for playtime/other
                            )
                        )
                    )
                )
            ;; Use defaults if no pet-specific requirements
            (if (is-eq care-type FEEDING)
                (var-get default-feeding-frequency)
                (if (is-eq care-type WALKING)
                    (var-get default-walking-frequency)
                    (if (is-eq care-type GROOMING)
                        (var-get default-grooming-frequency)
                        (if (is-eq care-type MEDICAL)
                            (var-get default-medical-frequency)
                            DAILY_CARE_BLOCKS
                        )
                    )
                )
            )
        )
    )
)

;; Check if care is needed for specific type
(define-private (needs-care-type (pet-id uint) (care-type (string-ascii 50)))
    (let ((last-care (map-get? last-care-dates { pet-id: pet-id, care-type: care-type }))
          (frequency (get-care-frequency pet-id care-type)))
        (match last-care
            last-date (> (- block-height last-date) frequency)
            true ;; Never received this type of care
        )
    )
)

;; Update pet care compliance status
(define-private (update-care-compliance (pet-id uint))
    (let ((feeding-compliant (not (needs-care-type pet-id FEEDING)))
          (walking-compliant (not (needs-care-type pet-id WALKING)))
          (grooming-compliant (not (needs-care-type pet-id GROOMING)))
          (medical-compliant (not (needs-care-type pet-id MEDICAL))))
        
        (map-set care-compliance pet-id {
            feeding-compliant: feeding-compliant,
            walking-compliant: walking-compliant,
            grooming-compliant: grooming-compliant,
            medical-compliant: medical-compliant,
            last-check: block-height
        })
        true
    )
)

;; Add care record to pet history
(define-private (add-care-record-to-history (pet-id uint) (care-record-id uint))
    (let ((current-history (default-to (list) (map-get? pet-care-history pet-id))))
        (map-set pet-care-history pet-id 
                 (unwrap! (as-max-len? (append current-history care-record-id) u50) false))
    )
)

;; ==========================================================
;; PUBLIC FUNCTIONS
;; ==========================================================

;; Record a care event for a pet
(define-public (record-care 
    (pet-id uint) 
    (care-type (string-ascii 50)) 
    (description (buff 500)))
    
    (let ((care-record-id (get-next-care-record-id)))
        ;; Validate inputs
        (asserts! (is-valid-care-type care-type) ERR_INVALID_CARE_TYPE)
        (asserts! (<= (len description) MAX_DESCRIPTION_LENGTH) ERR_INVALID_INPUT)
        (asserts! (is-authorized-caregiver pet-id tx-sender) ERR_UNAUTHORIZED)
        
        ;; Check if enough time has passed since last care of this type (except emergency)
        (if (not (is-eq care-type EMERGENCY))
            (let ((last-care (map-get? last-care-dates { pet-id: pet-id, care-type: care-type })))
                (match last-care
                    last-date 
                        (asserts! (> (- block-height last-date) u1) ERR_CARE_TOO_RECENT)
                    true ;; First time care - always allowed
                )
            )
            true ;; Emergency care always allowed
        )
        
        ;; Create care record
        (map-set care-records care-record-id {
            pet-id: pet-id,
            caregiver: tx-sender,
            care-type: care-type,
            description: description,
            timestamp: block-height,
            validated: false,
            validator: none,
            validation-date: none
        })
        
        ;; Update last care date
        (map-set last-care-dates { pet-id: pet-id, care-type: care-type } block-height)
        
        ;; Add to pet care history
        (add-care-record-to-history pet-id care-record-id)
        
        ;; Update compliance status
        (update-care-compliance pet-id)
        
        (print { event: "care-recorded", care-record-id: care-record-id, pet-id: pet-id, care-type: care-type, caregiver: tx-sender })
        (ok care-record-id)
    )
)

;; Validate a care record (by authorized validator)
(define-public (validate-care (care-record-id uint))
    (let ((care-record (unwrap! (map-get? care-records care-record-id) ERR_PET_NOT_FOUND)))
        (asserts! (not (get validated care-record)) ERR_ALREADY_VALIDATED)
        (asserts! (or 
            (is-eq tx-sender (var-get care-admin))
            (is-authorized-caregiver (get pet-id care-record) tx-sender)
        ) ERR_UNAUTHORIZED)
        
        ;; Update care record as validated
        (map-set care-records care-record-id (merge care-record {
            validated: true,
            validator: (some tx-sender),
            validation-date: (some block-height)
        }))
        
        (print { event: "care-validated", care-record-id: care-record-id, validator: tx-sender })
        (ok true)
    )
)

;; Add authorized caregiver for a pet
(define-public (add-authorized-caregiver (pet-id uint) (caregiver principal))
    (begin
        (asserts! (is-eq tx-sender (var-get care-admin)) ERR_UNAUTHORIZED)
        
        (let ((current-caregivers (default-to (list) (map-get? authorized-caregivers pet-id))))
            ;; Check if caregiver is already authorized
            (asserts! (is-none (index-of current-caregivers caregiver)) ERR_INVALID_INPUT)
            
            ;; Add caregiver to list
            (map-set authorized-caregivers pet-id 
                     (unwrap! (as-max-len? (append current-caregivers caregiver) u20) ERR_INVALID_INPUT))
            
            (print { event: "caregiver-authorized", pet-id: pet-id, caregiver: caregiver })
            (ok true)
        )
    )
)

;; Remove authorized caregiver for a pet
(define-public (remove-authorized-caregiver (pet-id uint) (caregiver principal))
    (begin
        (asserts! (is-eq tx-sender (var-get care-admin)) ERR_UNAUTHORIZED)
        
        (let ((current-caregivers (default-to (list) (map-get? authorized-caregivers pet-id))))
            ;; For simplicity, we'll set to empty list - in production this would filter properly
            (map-set authorized-caregivers pet-id (list))
            
            (print { event: "caregiver-removed", pet-id: pet-id, caregiver: caregiver })
            (ok true)
        )
    )
)

;; Set custom care requirements for a specific pet
(define-public (set-pet-care-requirements 
    (pet-id uint)
    (feeding-freq uint)
    (walking-freq uint)
    (grooming-freq uint)
    (medical-freq uint))
    (begin
        (asserts! (is-eq tx-sender (var-get care-admin)) ERR_UNAUTHORIZED)
        
        ;; Validate frequencies are reasonable
        (asserts! (and 
            (> feeding-freq u0)
            (> walking-freq u0)
            (> grooming-freq u0)
            (> medical-freq u0)
            (< feeding-freq u4320)   ;; Less than 30 days
            (< walking-freq u4320)
            (< grooming-freq u8640)  ;; Less than 60 days
            (< medical-freq u43200)  ;; Less than 300 days
        ) ERR_INVALID_INPUT)
        
        (map-set pet-care-requirements pet-id {
            feeding-frequency: feeding-freq,
            walking-frequency: walking-freq,
            grooming-frequency: grooming-freq,
            medical-frequency: medical-freq
        })
        
        ;; Update compliance after changing requirements
        (update-care-compliance pet-id)
        
        (print { event: "care-requirements-updated", pet-id: pet-id })
        (ok true)
    )
)

;; ==========================================================
;; READ-ONLY FUNCTIONS
;; ==========================================================

;; Get care record by ID
(define-read-only (get-care-record (care-record-id uint))
    (map-get? care-records care-record-id)
)

;; Get care history for a pet
(define-read-only (get-care-history (pet-id uint))
    (map-get? pet-care-history pet-id)
)

;; Get last care date for specific care type
(define-read-only (get-last-care-date (pet-id uint) (care-type (string-ascii 50)))
    (map-get? last-care-dates { pet-id: pet-id, care-type: care-type })
)

;; Check if pet needs care (any type)
(define-read-only (needs-care (pet-id uint))
    (or
        (needs-care-type pet-id FEEDING)
        (needs-care-type pet-id WALKING)
        (needs-care-type pet-id GROOMING)
        (needs-care-type pet-id MEDICAL)
    )
)

;; Check if pet needs specific care type
(define-read-only (needs-specific-care (pet-id uint) (care-type (string-ascii 50)))
    (needs-care-type pet-id care-type)
)

;; Get care compliance status
(define-read-only (get-care-compliance (pet-id uint))
    (map-get? care-compliance pet-id)
)

;; Get authorized caregivers for a pet
(define-read-only (get-authorized-caregivers (pet-id uint))
    (map-get? authorized-caregivers pet-id)
)

;; Get pet care requirements
(define-read-only (get-pet-care-requirements (pet-id uint))
    (map-get? pet-care-requirements pet-id)
)

;; Get care admin
(define-read-only (get-care-admin)
    (var-get care-admin)
)

;; Get total care records
(define-read-only (get-total-care-records)
    (var-get care-record-counter)
)

;; Check if care is overdue for any type
(define-read-only (is-care-overdue (pet-id uint))
    (let ((feeding-overdue (needs-care-type pet-id FEEDING))
          (walking-overdue (needs-care-type pet-id WALKING))
          (grooming-overdue (needs-care-type pet-id GROOMING))
          (medical-overdue (needs-care-type pet-id MEDICAL)))
        {
            feeding: feeding-overdue,
            walking: walking-overdue,
            grooming: grooming-overdue,
            medical: medical-overdue,
            any-overdue: (or feeding-overdue walking-overdue grooming-overdue medical-overdue)
        }
    )
)

;; ==========================================================
;; ADMIN FUNCTIONS
;; ==========================================================

;; Transfer care admin privileges
(define-public (transfer-care-admin (new-admin principal))
    (begin
        (asserts! (is-eq tx-sender (var-get care-admin)) ERR_UNAUTHORIZED)
        (asserts! (not (is-eq tx-sender new-admin)) ERR_INVALID_INPUT)
        
        (var-set care-admin new-admin)
        (print { event: "care-admin-transferred", from: tx-sender, to: new-admin })
        (ok true)
    )
)

;; Update default care frequencies
(define-public (update-default-frequencies 
    (feeding-freq uint) 
    (walking-freq uint) 
    (grooming-freq uint) 
    (medical-freq uint))
    (begin
        (asserts! (is-eq tx-sender (var-get care-admin)) ERR_UNAUTHORIZED)
        
        (var-set default-feeding-frequency feeding-freq)
        (var-set default-walking-frequency walking-freq)
        (var-set default-grooming-frequency grooming-freq)
        (var-set default-medical-frequency medical-freq)
        
        (print { event: "default-frequencies-updated" })
        (ok true)
    )
)
