;; Community Event Platform Smart Contract
;; A decentralized event management system enabling trustless event creation,
;; registration, and payment processing on the Stacks blockchain. Organizers
;; can create events with custom parameters while participants can register
;; and pay admission fees through automated smart contract execution.

;; Error constants for validation and access control
(define-constant ERR-EVENT-DOES-NOT-EXIST u100)
(define-constant ERR-UNAUTHORIZED-ACCESS u101)
(define-constant ERR-EVENT-ALREADY-EXISTS u102)
(define-constant ERR-CAPACITY-EXCEEDED u103)
(define-constant ERR-ALREADY-REGISTERED u104)
(define-constant ERR-PAYMENT-FAILED u105)
(define-constant ERR-REGISTRATION-DISABLED u106)
(define-constant ERR-NAME-REQUIRED u107)
(define-constant ERR-DESCRIPTION-REQUIRED u108)
(define-constant ERR-LOCATION-REQUIRED u109)
(define-constant ERR-INVALID-TIMESTAMP u110)
(define-constant ERR-INVALID-CAPACITY u111)
(define-constant ERR-INVALID-FEE u112)
(define-constant ERR-INVALID-EVENT-ID u113)
(define-constant ERR-NOT-REGISTERED u114)

;; Platform capacity constraints
(define-constant platform-min-capacity u1)
(define-constant platform-max-capacity u1000)

;; Global counter tracking total events created
(define-data-var event-id-counter uint u0)

;; Core event data structure storing all event parameters
(define-map events
    uint
    {
        creator: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        venue: (string-ascii 200),
        scheduled-time: uint,
        capacity: uint,
        ticket-price: uint,
        registration-open: bool
    }
)

;; Registration tracking for event participants
(define-map registrations
    { event-id: uint, attendee: principal }
    bool
)

;; Counter tracking registered attendees per event
(define-map attendee-count
    uint
    uint
)

;; Validates that a string contains at least one character
(define-private (is-non-empty (text (string-ascii 500)))
    (> (len text) u0)
)

;; Confirms event ID exists in the system
(define-private (event-exists (id uint))
    (< id (var-get event-id-counter))
)

;; Verifies timestamp is set in the future
(define-private (is-future-date (timestamp uint))
    (> timestamp block-height)
)

;; Checks if capacity falls within allowed platform limits
(define-private (is-valid-capacity-range (cap uint))
    (and 
        (>= cap platform-min-capacity)
        (<= cap platform-max-capacity)
    )
)

;; Validates fee amount is acceptable
(define-private (is-acceptable-fee (amount uint))
    true
)

;; Safely retrieves event data with error handling
(define-private (fetch-event (id uint))
    (match (map-get? events id)
        event-data (ok event-data)
        (err ERR-EVENT-DOES-NOT-EXIST)
    )
)

;; Verifies caller is the event creator
(define-private (is-creator (id uint) (caller principal))
    (match (fetch-event id)
        success (is-eq caller (get creator success))
        failure false
    )
)

;; Gets current number of registered attendees
(define-private (get-attendee-total (id uint))
    (default-to u0 (map-get? attendee-count id))
)

;; Creates new event with comprehensive validation of all parameters
(define-public (create-event 
    (title (string-ascii 100))
    (description (string-ascii 500))
    (venue (string-ascii 200))
    (scheduled-time uint)
    (capacity uint)
    (ticket-price uint)
)
    (let 
        (
            (new-id (var-get event-id-counter))
        )
        ;; Validate all input parameters before proceeding
        (asserts! (is-non-empty title) (err ERR-NAME-REQUIRED))
        (asserts! (is-non-empty description) (err ERR-DESCRIPTION-REQUIRED))
        (asserts! (is-non-empty venue) (err ERR-LOCATION-REQUIRED))
        (asserts! (is-future-date scheduled-time) (err ERR-INVALID-TIMESTAMP))
        (asserts! (is-valid-capacity-range capacity) (err ERR-INVALID-CAPACITY))
        (asserts! (is-acceptable-fee ticket-price) (err ERR-INVALID-FEE))
        
        ;; Increment counter for next event
        (var-set event-id-counter (+ new-id u1))
        
        ;; Store event details in registry
        (map-set events new-id {
            creator: tx-sender,
            title: title,
            description: description,
            venue: venue,
            scheduled-time: scheduled-time,
            capacity: capacity,
            ticket-price: ticket-price,
            registration-open: true
        })
        
        ;; Initialize attendee counter at zero
        (map-set attendee-count new-id u0)
        
        (ok new-id)
    )
)

;; Updates event details with creator authorization
(define-public (modify-event 
    (id uint)
    (updated-title (string-ascii 100))
    (updated-description (string-ascii 500))
    (updated-venue (string-ascii 200))
    (updated-time uint)
    (updated-capacity uint)
    (updated-price uint)
)
    (let
        (
            (existing-event (unwrap! (fetch-event id) (err ERR-EVENT-DOES-NOT-EXIST)))
            (current-attendees (get-attendee-total id))
        )
        ;; Verify permissions and validate inputs
        (asserts! (event-exists id) (err ERR-INVALID-EVENT-ID))
        (asserts! (is-creator id tx-sender) (err ERR-UNAUTHORIZED-ACCESS))
        (asserts! (is-non-empty updated-title) (err ERR-NAME-REQUIRED))
        (asserts! (is-non-empty updated-description) (err ERR-DESCRIPTION-REQUIRED))
        (asserts! (is-non-empty updated-venue) (err ERR-LOCATION-REQUIRED))
        (asserts! (is-future-date updated-time) (err ERR-INVALID-TIMESTAMP))
        (asserts! (is-valid-capacity-range updated-capacity) (err ERR-INVALID-CAPACITY))
        (asserts! (is-acceptable-fee updated-price) (err ERR-INVALID-FEE))
        (asserts! (>= updated-capacity current-attendees) (err ERR-CAPACITY-EXCEEDED))
        
        ;; Apply updates while preserving creator and registration status
        (map-set events id {
            creator: (get creator existing-event),
            title: updated-title,
            description: updated-description,
            venue: updated-venue,
            scheduled-time: updated-time,
            capacity: updated-capacity,
            ticket-price: updated-price,
            registration-open: (get registration-open existing-event)
        })
        
        (ok true)
    )
)

;; Disables new registrations for specified event
(define-public (disable-registration (id uint))
    (let
        (
            (existing-event (unwrap! (fetch-event id) (err ERR-EVENT-DOES-NOT-EXIST)))
        )
        (asserts! (event-exists id) (err ERR-INVALID-EVENT-ID))
        (asserts! (is-creator id tx-sender) (err ERR-UNAUTHORIZED-ACCESS))
        
        ;; Update registration status to closed
        (map-set events id 
            (merge existing-event { registration-open: false })
        )
        
        (ok true)
    )
)

;; Enables new registrations for specified event
(define-public (enable-registration (id uint))
    (let
        (
            (existing-event (unwrap! (fetch-event id) (err ERR-EVENT-DOES-NOT-EXIST)))
        )
        (asserts! (event-exists id) (err ERR-INVALID-EVENT-ID))
        (asserts! (is-creator id tx-sender) (err ERR-UNAUTHORIZED-ACCESS))
        
        ;; Update registration status to open
        (map-set events id 
            (merge existing-event { registration-open: true })
        )
        
        (ok true)
    )
)

;; Registers caller for event with automatic payment processing
(define-public (register-attendee (id uint))
    (let 
        (
            (event-data (unwrap! (fetch-event id) (err ERR-EVENT-DOES-NOT-EXIST)))
            (current-total (get-attendee-total id))
            (registration-key { event-id: id, attendee: tx-sender })
        )
        ;; Validate registration eligibility
        (asserts! (event-exists id) (err ERR-INVALID-EVENT-ID))
        (asserts! (get registration-open event-data) (err ERR-REGISTRATION-DISABLED))
        (asserts! (< current-total (get capacity event-data)) (err ERR-CAPACITY-EXCEEDED))
        (asserts! (is-none (map-get? registrations registration-key)) (err ERR-ALREADY-REGISTERED))
        
        ;; Process payment if ticket price is set
        (if (> (get ticket-price event-data) u0)
            (unwrap! (stx-transfer? (get ticket-price event-data) tx-sender (get creator event-data)) 
                     (err ERR-PAYMENT-FAILED))
            true
        )
        
        ;; Record registration and increment counter
        (map-set registrations registration-key true)
        (map-set attendee-count id (+ current-total u1))
        
        (ok true)
    )
)

;; Removes caller's registration from event
(define-public (cancel-registration (id uint))
    (let
        (
            (event-data (unwrap! (fetch-event id) (err ERR-EVENT-DOES-NOT-EXIST)))
            (registration-key { event-id: id, attendee: tx-sender })
            (current-total (get-attendee-total id))
        )
        ;; Validate cancellation request
        (asserts! (event-exists id) (err ERR-INVALID-EVENT-ID))
        (asserts! (is-some (map-get? registrations registration-key)) (err ERR-NOT-REGISTERED))
        (asserts! (> current-total u0) (err ERR-EVENT-DOES-NOT-EXIST))
        
        ;; Remove registration and decrement counter
        (map-delete registrations registration-key)
        (map-set attendee-count id (- current-total u1))
        
        (ok true)
    )
)

;; Retrieves complete event information
(define-read-only (get-event-info (id uint))
    (begin
        (asserts! (event-exists id) (err ERR-INVALID-EVENT-ID))
        (fetch-event id)
    )
)

;; Checks if principal is registered for event
(define-read-only (check-registration (id uint) (attendee principal))
    (begin
        (asserts! (event-exists id) (err ERR-INVALID-EVENT-ID))
        (ok (default-to false 
            (map-get? registrations { event-id: id, attendee: attendee })
        ))
    )
)

;; Returns total registered attendees for event
(define-read-only (get-registration-count (id uint))
    (begin
        (asserts! (event-exists id) (err ERR-INVALID-EVENT-ID))
        (ok (get-attendee-total id))
    )
)

;; Verifies if principal is event creator
(define-read-only (verify-creator (id uint) (potential-creator principal))
    (begin
        (asserts! (event-exists id) (err ERR-INVALID-EVENT-ID))
        (ok (is-creator id potential-creator))
    )
)

;; Returns current registration status for event
(define-read-only (get-registration-state (id uint))
    (begin
        (asserts! (event-exists id) (err ERR-INVALID-EVENT-ID))
        (match (map-get? events id)
            event-data (ok (get registration-open event-data))
            (err ERR-EVENT-DOES-NOT-EXIST)
        )
    )
)

;; Confirms whether event ID is valid
(define-read-only (validate-event-id (id uint))
    (begin
        (asserts! (event-exists id) (err ERR-INVALID-EVENT-ID))
        (ok (is-some (map-get? events id)))
    )
)

;; Calculates remaining capacity for event
(define-read-only (get-remaining-capacity (id uint))
    (begin
        (asserts! (event-exists id) (err ERR-INVALID-EVENT-ID))
        (match (map-get? events id)
            event-data 
            (ok (- (get capacity event-data) (get-attendee-total id)))
            (err ERR-EVENT-DOES-NOT-EXIST)
        )
    )
)

;; Returns total number of events on platform
(define-read-only (get-platform-event-count)
    (ok (var-get event-id-counter))
)

;; Provides comprehensive analytics for event
(define-read-only (get-event-analytics (id uint))
    (begin
        (asserts! (event-exists id) (err ERR-INVALID-EVENT-ID))
        (match (map-get? events id)
            event-data 
            (let
                (
                    (registered (get-attendee-total id))
                    (max-capacity (get capacity event-data))
                )
                (ok {
                    registered-participants: registered,
                    total-capacity: max-capacity,
                    available-spots: (- max-capacity registered),
                    is-full: (is-eq registered max-capacity),
                    accepting-registrations: (get registration-open event-data)
                })
            )
            (err ERR-EVENT-DOES-NOT-EXIST)
        )
    )
)