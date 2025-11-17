;; Community Wellness Hub
;; A decentralized platform for holistic community wellness coordination
;; managing mental health support, fitness programs, and wellness education

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-program-full (err u105))
(define-constant err-not-enrolled (err u106))
(define-constant err-already-enrolled (err u107))
(define-constant err-not-instructor (err u108))
(define-constant err-inactive (err u109))

;; Data Variables
(define-data-var program-nonce uint u0)
(define-data-var instructor-nonce uint u0)
(define-data-var group-nonce uint u0)
(define-data-var resource-nonce uint u0)

;; Data Maps

;; Wellness instructors
(define-map instructors
    principal
    {
        certified: bool,
        specialization: (string-ascii 100),
        programs-led: uint,
        rating: uint,
        active: bool
    }
)

;; Wellness programs
(define-map wellness-programs
    uint
    {
        instructor: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        category: (string-ascii 50),
        max-participants: uint,
        enrolled-count: uint,
        start-date: uint,
        duration: uint,
        active: bool
    }
)

;; Program enrollments
(define-map enrollments
    {program-id: uint, participant: principal}
    {
        enrolled-at: uint,
        attendance: uint,
        progress-score: uint,
        completed: bool
    }
)

;; Participant wellness records
(define-map participant-records
    principal
    {
        programs-joined: uint,
        programs-completed: uint,
        groups-joined: uint,
        wellness-score: uint,
        joined-at: uint
    }
)

;; Support groups
(define-map support-groups
    uint
    {
        facilitator: principal,
        name: (string-ascii 100),
        focus-area: (string-ascii 100),
        meeting-schedule: (string-ascii 200),
        member-count: uint,
        active: bool,
        created-at: uint
    }
)

;; Group memberships
(define-map group-memberships
    {group-id: uint, member: principal}
    {
        joined-at: uint,
        active: bool
    }
)

;; Wellness resources
(define-map wellness-resources
    uint
    {
        provider: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        resource-type: (string-ascii 50),
        access-count: uint,
        created-at: uint
    }
)

;; Wellness assessments
(define-map assessments
    {participant: principal, assessment-date: uint}
    {
        physical-score: uint,
        mental-score: uint,
        social-score: uint,
        overall-score: uint,
        notes: (string-ascii 300)
    }
)

;; Read-only functions

(define-read-only (get-instructor (instructor principal))
    (map-get? instructors instructor)
)

(define-read-only (get-program (program-id uint))
    (map-get? wellness-programs program-id)
)

(define-read-only (get-enrollment (program-id uint) (participant principal))
    (map-get? enrollments {program-id: program-id, participant: participant})
)

(define-read-only (get-participant-record (participant principal))
    (map-get? participant-records participant)
)

(define-read-only (get-support-group (group-id uint))
    (map-get? support-groups group-id)
)

(define-read-only (get-group-membership (group-id uint) (member principal))
    (map-get? group-memberships {group-id: group-id, member: member})
)

(define-read-only (get-resource (resource-id uint))
    (map-get? wellness-resources resource-id)
)

(define-read-only (get-assessment (participant principal) (assessment-date uint))
    (map-get? assessments {participant: participant, assessment-date: assessment-date})
)

(define-read-only (is-instructor-certified (instructor principal))
    (match (map-get? instructors instructor)
        instructor-data (ok (get certified instructor-data))
        (ok false)
    )
)

;; Public functions

;; Register as wellness instructor
(define-public (register-instructor (specialization (string-ascii 100)))
    (let
        (
            (instructor tx-sender)
        )
        (asserts! (> (len specialization) u0) err-invalid-input)
        (asserts! (is-none (map-get? instructors instructor)) err-already-exists)
        
        (map-set instructors instructor {
            certified: false,
            specialization: specialization,
            programs-led: u0,
            rating: u50,
            active: true
        })
        
        (ok true)
    )
)

;; Certify instructor
(define-public (certify-instructor (instructor principal) (certified bool))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-some (map-get? instructors instructor)) err-not-found)
        
        (match (map-get? instructors instructor)
            instructor-data
                (ok (map-set instructors instructor
                    (merge instructor-data {certified: certified})))
            err-not-found
        )
    )
)

;; Create wellness program
(define-public (create-program
    (title (string-ascii 100))
    (description (string-ascii 500))
    (category (string-ascii 50))
    (max-participants uint)
    (start-date uint)
    (duration uint))
    (let
        (
            (program-id (+ (var-get program-nonce) u1))
            (instructor tx-sender)
        )
        (asserts! (> (len title) u0) err-invalid-input)
        (asserts! (> max-participants u0) err-invalid-input)
        
        (match (map-get? instructors instructor)
            instructor-data
                (begin
                    (asserts! (get certified instructor-data) err-unauthorized)
                    
                    (map-set wellness-programs program-id {
                        instructor: instructor,
                        title: title,
                        description: description,
                        category: category,
                        max-participants: max-participants,
                        enrolled-count: u0,
                        start-date: start-date,
                        duration: duration,
                        active: true
                    })
                    
                    (map-set instructors instructor
                        (merge instructor-data
                            {programs-led: (+ (get programs-led instructor-data) u1)}))
                    
                    (var-set program-nonce program-id)
                    (ok program-id)
                )
            err-not-instructor
        )
    )
)

;; Enroll in program
(define-public (enroll-in-program (program-id uint))
    (let
        (
            (participant tx-sender)
        )
        (match (map-get? wellness-programs program-id)
            program-data
                (begin
                    (asserts! (get active program-data) err-inactive)
                    (asserts! (< (get enrolled-count program-data) (get max-participants program-data)) err-program-full)
                    (asserts! (is-none (map-get? enrollments {program-id: program-id, participant: participant})) err-already-enrolled)
                    
                    (map-set enrollments {program-id: program-id, participant: participant} {
                        enrolled-at: stacks-block-height,
                        attendance: u0,
                        progress-score: u0,
                        completed: false
                    })
                    
                    (map-set wellness-programs program-id
                        (merge program-data
                            {enrolled-count: (+ (get enrolled-count program-data) u1)}))
                    
                    (match (map-get? participant-records participant)
                        participant-data
                            (begin
                                (map-set participant-records participant
                                    (merge participant-data
                                        {programs-joined: (+ (get programs-joined participant-data) u1)}))
                                true)
                        (begin
                            (map-set participant-records participant {
                                programs-joined: u1,
                                programs-completed: u0,
                                groups-joined: u0,
                                wellness-score: u50,
                                joined-at: stacks-block-height
                            })
                            true)
                    )
                    
                    (ok true)
                )
            err-not-found
        )
    )
)

;; Update participant progress
(define-public (update-progress (program-id uint) (participant principal) (attendance uint) (progress-score uint))
    (let
        (
            (instructor tx-sender)
        )
        (asserts! (<= progress-score u100) err-invalid-input)
        
        (match (map-get? wellness-programs program-id)
            program-data
                (begin
                    (asserts! (is-eq (get instructor program-data) instructor) err-unauthorized)
                    
                    (match (map-get? enrollments {program-id: program-id, participant: participant})
                        enrollment-data
                            (begin
                                (map-set enrollments {program-id: program-id, participant: participant}
                                    (merge enrollment-data {
                                        attendance: attendance,
                                        progress-score: progress-score
                                    }))
                                (ok true)
                            )
                        err-not-enrolled
                    )
                )
            err-not-found
        )
    )
)

;; Complete program
(define-public (complete-program (program-id uint) (participant principal))
    (let
        (
            (instructor tx-sender)
        )
        (match (map-get? wellness-programs program-id)
            program-data
                (begin
                    (asserts! (is-eq (get instructor program-data) instructor) err-unauthorized)
                    
                    (match (map-get? enrollments {program-id: program-id, participant: participant})
                        enrollment-data
                            (begin
                                (map-set enrollments {program-id: program-id, participant: participant}
                                    (merge enrollment-data {completed: true}))
                                
                                (match (map-get? participant-records participant)
                                    participant-data
                                        (begin
                                            (map-set participant-records participant
                                                (merge participant-data
                                                    {programs-completed: (+ (get programs-completed participant-data) u1)}))
                                            true)
                                    true
                                )
                                
                                (ok true)
                            )
                        err-not-enrolled
                    )
                )
            err-not-found
        )
    )
)

;; Create support group
(define-public (create-support-group
    (name (string-ascii 100))
    (focus-area (string-ascii 100))
    (meeting-schedule (string-ascii 200)))
    (let
        (
            (group-id (+ (var-get group-nonce) u1))
            (facilitator tx-sender)
        )
        (asserts! (> (len name) u0) err-invalid-input)
        
        (map-set support-groups group-id {
            facilitator: facilitator,
            name: name,
            focus-area: focus-area,
            meeting-schedule: meeting-schedule,
            member-count: u0,
            active: true,
            created-at: stacks-block-height
        })
        
        (var-set group-nonce group-id)
        (ok group-id)
    )
)

;; Join support group
(define-public (join-support-group (group-id uint))
    (let
        (
            (member tx-sender)
        )
        (match (map-get? support-groups group-id)
            group-data
                (begin
                    (asserts! (get active group-data) err-inactive)
                    (asserts! (is-none (map-get? group-memberships {group-id: group-id, member: member})) err-already-enrolled)
                    
                    (map-set group-memberships {group-id: group-id, member: member} {
                        joined-at: stacks-block-height,
                        active: true
                    })
                    
                    (map-set support-groups group-id
                        (merge group-data
                            {member-count: (+ (get member-count group-data) u1)}))
                    
                    (match (map-get? participant-records member)
                        participant-data
                            (begin
                                (map-set participant-records member
                                    (merge participant-data
                                        {groups-joined: (+ (get groups-joined participant-data) u1)}))
                                true)
                        (begin
                            (map-set participant-records member {
                                programs-joined: u0,
                                programs-completed: u0,
                                groups-joined: u1,
                                wellness-score: u50,
                                joined-at: stacks-block-height
                            })
                            true)
                    )
                    
                    (ok true)
                )
            err-not-found
        )
    )
)

;; Add wellness resource
(define-public (add-resource
    (title (string-ascii 100))
    (description (string-ascii 500))
    (resource-type (string-ascii 50)))
    (let
        (
            (resource-id (+ (var-get resource-nonce) u1))
            (provider tx-sender)
        )
        (asserts! (> (len title) u0) err-invalid-input)
        
        (map-set wellness-resources resource-id {
            provider: provider,
            title: title,
            description: description,
            resource-type: resource-type,
            access-count: u0,
            created-at: stacks-block-height
        })
        
        (var-set resource-nonce resource-id)
        (ok resource-id)
    )
)

;; Record assessment
(define-public (record-assessment
    (participant principal)
    (physical-score uint)
    (mental-score uint)
    (social-score uint)
    (notes (string-ascii 300)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= physical-score u100) err-invalid-input)
        (asserts! (<= mental-score u100) err-invalid-input)
        (asserts! (<= social-score u100) err-invalid-input)
        
        (let
            (
                (overall (/ (+ (+ physical-score mental-score) social-score) u3))
            )
            (map-set assessments {participant: participant, assessment-date: stacks-block-height} {
                physical-score: physical-score,
                mental-score: mental-score,
                social-score: social-score,
                overall-score: overall,
                notes: notes
            })
            
            (match (map-get? participant-records participant)
                participant-data
                    (ok (map-set participant-records participant
                        (merge participant-data {wellness-score: overall})))
                (ok true)
            )
        )
    )
)

;; Update program status
(define-public (update-program-status (program-id uint) (active bool))
    (match (map-get? wellness-programs program-id)
        program-data
            (begin
                (asserts! (is-eq tx-sender (get instructor program-data)) err-unauthorized)
                (ok (map-set wellness-programs program-id
                    (merge program-data {active: active})))
            )
        err-not-found
    )
)

;; Update group status
(define-public (update-group-status (group-id uint) (active bool))
    (match (map-get? support-groups group-id)
        group-data
            (begin
                (asserts! (is-eq tx-sender (get facilitator group-data)) err-unauthorized)
                (ok (map-set support-groups group-id
                    (merge group-data {active: active})))
            )
        err-not-found
    )
)

