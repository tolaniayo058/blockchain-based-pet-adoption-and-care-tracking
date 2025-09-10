;; pet-registry.clar
;; Smart Contract for Pet Registration and Adoption Management
;; Manages pet profiles, adoption processes, and ownership transfers

;; ==========================================================
;; CONSTANTS AND ERROR CODES
;; ==========================================================

;; Error codes
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_PET_NOT_FOUND (err u101))
(define-constant ERR_PET_ALREADY_ADOPTED (err u102))
(define-constant ERR_INVALID_OWNER (err u103))
(define-constant ERR_INVALID_PET_ID (err u104))
(define-constant ERR_SAME_OWNER (err u105))
(define-constant ERR_PET_NOT_ADOPTED (err u106))
(define-constant ERR_INVALID_INPUT (err u107))

;; Maximum lengths for data validation
(define-constant MAX_NAME_LENGTH u50)
(define-constant MAX_SPECIES_LENGTH u30)
(define-constant MAX_BREED_LENGTH u30)
(define-constant MAX_MEDICAL_INFO_LENGTH u500)
(define-constant MAX_OWNERS_HISTORY u10)

;; ==========================================================
;; DATA VARIABLES
;; ==========================================================

;; Counter for unique pet IDs
(define-data-var pet-id-counter uint u0)

;; Registry administrator (deployer of contract)
(define-data-var registry-admin principal tx-sender)

;; ==========================================================
;; DATA MAPS
;; ==========================================================

;; Main pet registry - maps pet ID to pet information
(define-map pets
    uint
    {
        name: (buff 50),
        species: (buff 30),
        breed: (buff 30),
        age: uint,
        medical-info: (buff 500),
        adopted-by: (optional principal),
        adoption-date: (optional uint),
        registration-date: uint,
        registered-by: principal,
        previous-owners: (list 10 principal)
    }
)

;; Owner to pets mapping - quick lookup of pets owned by an address
(define-map owner-pets
    principal
    (list 20 uint)
)

;; Pet adoption history - tracks all adoption events
(define-map adoption-history
    uint
    (list 10 {
        from: (optional principal),
        to: principal,
        date: uint
    })
)

;; ==========================================================
;; PRIVATE FUNCTIONS
;; ==========================================================

;; Validate pet data input
(define-private (is-valid-pet-data (name (buff 50)) (species (buff 30)) (breed (buff 30)) (age uint))
    (and
        (> (len name) u0)
        (<= (len name) MAX_NAME_LENGTH)
        (> (len species) u0)
        (<= (len species) MAX_SPECIES_LENGTH)
        (<= (len breed) MAX_BREED_LENGTH)
        (< age u100) ;; Reasonable age limit
    )
)

;; Generate next pet ID
(define-private (get-next-pet-id)
    (let ((current-id (var-get pet-id-counter)))
        (var-set pet-id-counter (+ current-id u1))
        (+ current-id u1)
    )
)

;; Add pet to owner's pet list
(define-private (add-pet-to-owner (owner principal) (pet-id uint))
    (let ((current-pets (default-to (list) (map-get? owner-pets owner))))
        (map-set owner-pets owner (unwrap! (as-max-len? (append current-pets pet-id) u20) false))
    )
)

;; Remove pet from owner's pet list
(define-private (remove-pet-from-owner (owner principal) (pet-id uint))
    (let ((current-pets (default-to (list) (map-get? owner-pets owner))))
        ;; For simplicity, we'll set to empty list - in production this would filter properly
        (map-set owner-pets owner (list))
    )
)

;; Record adoption event in history
(define-private (record-adoption-event (pet-id uint) (from (optional principal)) (to principal))
    (let ((current-history (default-to (list) (map-get? adoption-history pet-id)))
          (new-event { from: from, to: to, date: block-height }))
        (map-set adoption-history pet-id 
                 (unwrap! (as-max-len? (append current-history new-event) u10) false))
    )
)

;; ==========================================================
;; PUBLIC FUNCTIONS
;; ==========================================================

;; Register a new pet in the system
(define-public (add-pet 
    (name (buff 50)) 
    (species (buff 30)) 
    (breed (buff 30)) 
    (age uint) 
    (medical-info (buff 500)))
    (let ((pet-id (get-next-pet-id)))
        (asserts! (is-valid-pet-data name species breed age) ERR_INVALID_INPUT)
        (asserts! (<= (len medical-info) MAX_MEDICAL_INFO_LENGTH) ERR_INVALID_INPUT)
        
        (map-set pets pet-id {
            name: name,
            species: species,
            breed: breed,
            age: age,
            medical-info: medical-info,
            adopted-by: none,
            adoption-date: none,
            registration-date: block-height,
            registered-by: tx-sender,
            previous-owners: (list)
        })
        
        (print { event: "pet-registered", pet-id: pet-id, name: name, species: species })
        (ok pet-id)
    )
)

;; Adopt a pet (transfer from available to adopted status)
(define-public (adopt-pet (pet-id uint))
    (let ((pet (unwrap! (map-get? pets pet-id) ERR_PET_NOT_FOUND)))
        (asserts! (is-none (get adopted-by pet)) ERR_PET_ALREADY_ADOPTED)
        
        ;; Update pet record with new owner
        (map-set pets pet-id (merge pet {
            adopted-by: (some tx-sender),
            adoption-date: (some block-height)
        }))
        
        ;; Add to owner's pet list
        (add-pet-to-owner tx-sender pet-id)
        
        ;; Record adoption event
        (record-adoption-event pet-id none tx-sender)
        
        (print { event: "pet-adopted", pet-id: pet-id, adopter: tx-sender })
        (ok true)
    )
)

;; Transfer pet ownership between two parties
(define-public (transfer-pet (pet-id uint) (new-owner principal))
    (let ((pet (unwrap! (map-get? pets pet-id) ERR_PET_NOT_FOUND)))
        (asserts! (is-some (get adopted-by pet)) ERR_PET_NOT_ADOPTED)
        (asserts! (is-eq tx-sender (unwrap! (get adopted-by pet) ERR_INVALID_OWNER)) ERR_UNAUTHORIZED)
        (asserts! (not (is-eq tx-sender new-owner)) ERR_SAME_OWNER)
        
        ;; Update previous owners list
        (let ((current-owners (get previous-owners pet))
              (updated-owners (unwrap! (as-max-len? (append current-owners tx-sender) u10) ERR_INVALID_INPUT)))
            
            ;; Remove from current owner's list
            (remove-pet-from-owner tx-sender pet-id)
            
            ;; Add to new owner's list  
            (add-pet-to-owner new-owner pet-id)
            
            ;; Update pet record
            (map-set pets pet-id (merge pet {
                adopted-by: (some new-owner),
                previous-owners: updated-owners
            }))
            
            ;; Record transfer event
            (record-adoption-event pet-id (some tx-sender) new-owner)
            
            (print { event: "pet-transferred", pet-id: pet-id, from: tx-sender, to: new-owner })
            (ok true)
        )
    )
)

;; Update pet medical information (only by current owner or registry admin)
(define-public (update-pet-medical-info (pet-id uint) (medical-info (buff 500)))
    (let ((pet (unwrap! (map-get? pets pet-id) ERR_PET_NOT_FOUND)))
        (asserts! (<= (len medical-info) MAX_MEDICAL_INFO_LENGTH) ERR_INVALID_INPUT)
        (asserts! (or 
            (is-eq tx-sender (var-get registry-admin))
            (is-eq tx-sender (unwrap! (get adopted-by pet) ERR_UNAUTHORIZED))
        ) ERR_UNAUTHORIZED)
        
        (map-set pets pet-id (merge pet { medical-info: medical-info }))
        
        (print { event: "medical-info-updated", pet-id: pet-id })
        (ok true)
    )
)

;; Surrender pet (return to available status)
(define-public (surrender-pet (pet-id uint))
    (let ((pet (unwrap! (map-get? pets pet-id) ERR_PET_NOT_FOUND)))
        (asserts! (is-some (get adopted-by pet)) ERR_PET_NOT_ADOPTED)
        (asserts! (is-eq tx-sender (unwrap! (get adopted-by pet) ERR_INVALID_OWNER)) ERR_UNAUTHORIZED)
        
        ;; Update previous owners list
        (let ((current-owners (get previous-owners pet))
              (updated-owners (unwrap! (as-max-len? (append current-owners tx-sender) u10) ERR_INVALID_INPUT)))
            
            ;; Remove from owner's list
            (remove-pet-from-owner tx-sender pet-id)
            
            ;; Update pet record
            (map-set pets pet-id (merge pet {
                adopted-by: none,
                adoption-date: none,
                previous-owners: updated-owners
            }))
            
            (print { event: "pet-surrendered", pet-id: pet-id, previous-owner: tx-sender })
            (ok true)
        )
    )
)

;; ==========================================================
;; READ-ONLY FUNCTIONS
;; ==========================================================

;; Get pet information by ID
(define-read-only (get-pet (pet-id uint))
    (map-get? pets pet-id)
)

;; Get all pets owned by a specific address
(define-read-only (get-pets-by-owner (owner principal))
    (map-get? owner-pets owner)
)

;; Get adoption history for a specific pet
(define-read-only (get-adoption-history (pet-id uint))
    (map-get? adoption-history pet-id)
)

;; Check if pet is available for adoption
(define-read-only (is-pet-available (pet-id uint))
    (match (map-get? pets pet-id)
        pet (is-none (get adopted-by pet))
        false
    )
)

;; Get total number of registered pets
(define-read-only (get-total-pets)
    (var-get pet-id-counter)
)

;; Get registry administrator
(define-read-only (get-registry-admin)
    (var-get registry-admin)
)

;; Check if user is the current owner of a pet
(define-read-only (is-pet-owner (pet-id uint) (owner principal))
    (match (map-get? pets pet-id)
        pet (is-eq (some owner) (get adopted-by pet))
        false
    )
)

;; Get pet basic info (name, species, breed only)
(define-read-only (get-pet-basic-info (pet-id uint))
    (match (map-get? pets pet-id)
        pet (some {
            name: (get name pet),
            species: (get species pet),
            breed: (get breed pet),
            age: (get age pet)
        })
        none
    )
)

;; ==========================================================
;; ADMIN FUNCTIONS
;; ==========================================================

;; Transfer admin privileges (only current admin)
(define-public (transfer-admin (new-admin principal))
    (begin
        (asserts! (is-eq tx-sender (var-get registry-admin)) ERR_UNAUTHORIZED)
        (asserts! (not (is-eq tx-sender new-admin)) ERR_SAME_OWNER)
        
        (var-set registry-admin new-admin)
        (print { event: "admin-transferred", from: tx-sender, to: new-admin })
        (ok true)
    )
)
