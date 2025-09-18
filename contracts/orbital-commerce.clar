;; Orbital Commerce Smart Contract
;; Manages space-based manufacturing, asteroid mining, and space tourism operations
;; version: 1.0
;; summary: Comprehensive space economy platform with orbital facilities and mining rights
;; description: Enables space manufacturing, asteroid mining claims, and space tourism bookings

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u200))
(define-constant ERR_INVALID_FACILITY (err u201))
(define-constant ERR_FACILITY_UNAVAILABLE (err u202))
(define-constant ERR_INSUFFICIENT_PAYMENT (err u203))
(define-constant ERR_INVALID_CLAIM (err u204))
(define-constant ERR_CLAIM_EXISTS (err u205))
(define-constant ERR_INVALID_BOOKING (err u206))
(define-constant ERR_SAFETY_NOT_CERTIFIED (err u207))
(define-constant ERR_INSURANCE_REQUIRED (err u208))
(define-constant ERR_MISSION_NOT_FOUND (err u209))
(define-constant ERR_RISK_TOO_HIGH (err u210))

;; Pricing Constants
(define-constant BASE_FACILITY_COST u50000)
(define-constant BASE_MINING_FEE u100000)
(define-constant BASE_TOURISM_COST u1000000)
(define-constant INVESTMENT_MIN u10000)
(define-constant MAX_RISK_SCORE u800)

;; Status Constants
(define-constant STATUS_AVAILABLE u0)
(define-constant STATUS_RESERVED u1)
(define-constant STATUS_ACTIVE u2)
(define-constant STATUS_MAINTENANCE u3)
(define-constant STATUS_COMPLETED u4)

;; Data Variables
(define-data-var facility-counter uint u0)
(define-data-var mining-claim-counter uint u0)
(define-data-var tourism-booking-counter uint u0)
(define-data-var mission-counter uint u0)
(define-data-var total-revenue uint u0)
(define-data-var contract-balance uint u0)

;; Data Maps

;; Orbital manufacturing facilities
(define-map orbital-facilities
  uint
  {
    owner: principal,
    facility-name: (string-ascii 64),
    location: (string-ascii 32), ;; LEO, GEO, Luna, etc.
    capacity: uint,
    specialization: (string-ascii 64),
    hourly-rate: uint,
    status: uint,
    safety-rating: uint,
    created-at: uint,
    total-bookings: uint,
    current-booking: (optional uint)
  }
)

;; Facility bookings
(define-map facility-bookings
  uint
  {
    facility-id: uint,
    customer: principal,
    start-time: uint,
    duration: uint,
    production-type: (string-ascii 64),
    total-cost: uint,
    status: uint,
    materials-supplied: bool,
    delivery-destination: (string-ascii 32),
    quality-certified: bool
  }
)

;; Asteroid mining claims
(define-map mining-claims
  uint
  {
    claimant: principal,
    asteroid-designation: (string-ascii 32),
    coordinates: (string-ascii 64),
    claim-size: uint, ;; in cubic kilometers
    resource-type: (string-ascii 32),
    estimated-value: uint,
    registration-fee: uint,
    status: uint,
    expiry-date: uint,
    environmental-impact: uint,
    permits-approved: bool
  }
)

;; Space tourism bookings
(define-map tourism-bookings
  uint
  {
    customer: principal,
    tour-type: (string-ascii 32), ;; suborbital, orbital, lunar, mars
    departure-date: uint,
    duration: uint,
    passenger-count: uint,
    total-cost: uint,
    safety-certified: bool,
    insurance-policy: (string-ascii 64),
    emergency-contact: principal,
    medical-clearance: bool,
    status: uint
  }
)

;; Space mission investments
(define-map mission-investments
  uint
  {
    mission-name: (string-ascii 64),
    mission-type: (string-ascii 32),
    funding-goal: uint,
    current-funding: uint,
    risk-score: uint,
    expected-return: uint,
    duration-months: uint,
    lead-organization: principal,
    investor-count: uint,
    launch-date: uint,
    status: uint
  }
)

;; Individual investments in missions
(define-map investor-positions
  { mission-id: uint, investor: principal }
  {
    investment-amount: uint,
    investment-date: uint,
    expected-share: uint
  }
)

;; Space supply chain tracking
(define-map supply-shipments
  uint
  {
    shipment-id: uint,
    origin: (string-ascii 32),
    destination: (string-ascii 32),
    cargo-type: (string-ascii 64),
    weight: uint,
    value: uint,
    launch-date: uint,
    estimated-arrival: uint,
    tracking-status: (string-ascii 32),
    insurance-covered: bool
  }
)

;; User statistics and reputation
(define-map space-entrepreneurs
  principal
  {
    facilities-owned: uint,
    mining-claims: uint,
    tourism-bookings: uint,
    missions-funded: uint,
    total-invested: uint,
    reputation-score: uint,
    safety-violations: uint,
    member-since: uint
  }
)

;; Public Functions

;; Register new orbital manufacturing facility
(define-public (register-facility (name (string-ascii 64)) (location (string-ascii 32)) (capacity uint) 
                                  (specialization (string-ascii 64)) (hourly-rate uint))
  (let (
    (facility-id (+ (var-get facility-counter) u1))
    (current-block block-height)
  )
    (asserts! (> capacity u0) ERR_INVALID_FACILITY)
    (asserts! (> hourly-rate u0) ERR_INVALID_FACILITY)
    
    ;; Create facility entry
    (map-set orbital-facilities facility-id {
      owner: tx-sender,
      facility-name: name,
      location: location,
      capacity: capacity,
      specialization: specialization,
      hourly-rate: hourly-rate,
      status: STATUS_AVAILABLE,
      safety-rating: u1000, ;; Starting safety rating
      created-at: current-block,
      total-bookings: u0,
      current-booking: none
    })
    
    ;; Update user stats
    (update-entrepreneur-stats tx-sender u1 u0 u0 u0 u0)
    
    ;; Update counter
    (var-set facility-counter facility-id)
    
    (ok facility-id)
  )
)

;; Book orbital manufacturing facility
(define-public (book-facility (facility-id uint) (start-time uint) (duration uint) 
                              (production-type (string-ascii 64)) (delivery-dest (string-ascii 32)))
  (let (
    (facility (unwrap! (map-get? orbital-facilities facility-id) ERR_INVALID_FACILITY))
    (booking-id (+ (get total-bookings facility) u1))
    (total-cost (* (get hourly-rate facility) duration))
  )
    (asserts! (is-eq (get status facility) STATUS_AVAILABLE) ERR_FACILITY_UNAVAILABLE)
    (asserts! (> duration u0) ERR_INVALID_BOOKING)
    (asserts! (>= (stx-get-balance tx-sender) total-cost) ERR_INSUFFICIENT_PAYMENT)
    
    ;; Transfer payment
    (try! (stx-transfer? total-cost tx-sender (as-contract tx-sender)))
    
    ;; Create booking
    (map-set facility-bookings booking-id {
      facility-id: facility-id,
      customer: tx-sender,
      start-time: start-time,
      duration: duration,
      production-type: production-type,
      total-cost: total-cost,
      status: STATUS_RESERVED,
      materials-supplied: false,
      delivery-destination: delivery-dest,
      quality-certified: false
    })
    
    ;; Update facility
    (map-set orbital-facilities facility-id (merge facility {
      status: STATUS_RESERVED,
      total-bookings: booking-id,
      current-booking: (some booking-id)
    }))
    
    ;; Update revenue
    (var-set total-revenue (+ (var-get total-revenue) total-cost))
    (var-set contract-balance (+ (var-get contract-balance) total-cost))
    
    (ok booking-id)
  )
)

;; Register asteroid mining claim
(define-public (register-mining-claim (asteroid-designation (string-ascii 32)) (coordinates (string-ascii 64))
                                     (claim-size uint) (resource-type (string-ascii 32)) (estimated-value uint))
  (let (
    (claim-id (+ (var-get mining-claim-counter) u1))
    (registration-fee (+ BASE_MINING_FEE (* claim-size u1000)))
    (expiry-date (+ block-height u525600)) ;; ~1 year in blocks
  )
    (asserts! (> claim-size u0) ERR_INVALID_CLAIM)
    (asserts! (>= (stx-get-balance tx-sender) registration-fee) ERR_INSUFFICIENT_PAYMENT)
    
    ;; Check if claim already exists
    (asserts! (is-none (get-existing-claim asteroid-designation)) ERR_CLAIM_EXISTS)
    
    ;; Transfer registration fee
    (try! (stx-transfer? registration-fee tx-sender (as-contract tx-sender)))
    
    ;; Create mining claim
    (map-set mining-claims claim-id {
      claimant: tx-sender,
      asteroid-designation: asteroid-designation,
      coordinates: coordinates,
      claim-size: claim-size,
      resource-type: resource-type,
      estimated-value: estimated-value,
      registration-fee: registration-fee,
      status: STATUS_ACTIVE,
      expiry-date: expiry-date,
      environmental-impact: u0,
      permits-approved: false
    })
    
    ;; Update user stats
    (update-entrepreneur-stats tx-sender u0 u1 u0 u0 u0)
    
    ;; Update counter and revenue
    (var-set mining-claim-counter claim-id)
    (var-set total-revenue (+ (var-get total-revenue) registration-fee))
    (var-set contract-balance (+ (var-get contract-balance) registration-fee))
    
    (ok claim-id)
  )
)

;; Book space tourism experience
(define-public (book-space-tourism (tour-type (string-ascii 32)) (departure-date uint) (duration uint)
                                  (passenger-count uint) (insurance-policy (string-ascii 64)))
  (let (
    (booking-id (+ (var-get tourism-booking-counter) u1))
    (base-cost (get-tourism-base-cost tour-type))
    (total-cost (* base-cost passenger-count))
  )
    (asserts! (> passenger-count u0) ERR_INVALID_BOOKING)
    (asserts! (> duration u0) ERR_INVALID_BOOKING)
    (asserts! (>= (stx-get-balance tx-sender) total-cost) ERR_INSUFFICIENT_PAYMENT)
    
    ;; Transfer payment
    (try! (stx-transfer? total-cost tx-sender (as-contract tx-sender)))
    
    ;; Create tourism booking
    (map-set tourism-bookings booking-id {
      customer: tx-sender,
      tour-type: tour-type,
      departure-date: departure-date,
      duration: duration,
      passenger-count: passenger-count,
      total-cost: total-cost,
      safety-certified: false,
      insurance-policy: insurance-policy,
      emergency-contact: tx-sender,
      medical-clearance: false,
      status: STATUS_RESERVED
    })
    
    ;; Update user stats
    (update-entrepreneur-stats tx-sender u0 u0 u1 u0 u0)
    
    ;; Update counter and revenue
    (var-set tourism-booking-counter booking-id)
    (var-set total-revenue (+ (var-get total-revenue) total-cost))
    (var-set contract-balance (+ (var-get contract-balance) total-cost))
    
    (ok booking-id)
  )
)

;; Invest in space mission
(define-public (invest-in-mission (mission-id uint) (investment-amount uint))
  (let (
    (mission (unwrap! (map-get? mission-investments mission-id) ERR_MISSION_NOT_FOUND))
    (existing-position (map-get? investor-positions { mission-id: mission-id, investor: tx-sender }))
  )
    (asserts! (>= investment-amount INVESTMENT_MIN) ERR_INSUFFICIENT_PAYMENT)
    (asserts! (<= (get risk-score mission) MAX_RISK_SCORE) ERR_RISK_TOO_HIGH)
    (asserts! (>= (stx-get-balance tx-sender) investment-amount) ERR_INSUFFICIENT_PAYMENT)
    
    ;; Transfer investment
    (try! (stx-transfer? investment-amount tx-sender (as-contract tx-sender)))
    
    ;; Update or create investor position
    (match existing-position
      position (map-set investor-positions { mission-id: mission-id, investor: tx-sender }
                       (merge position { investment-amount: (+ (get investment-amount position) investment-amount) }))
      (map-set investor-positions { mission-id: mission-id, investor: tx-sender }
               {
                 investment-amount: investment-amount,
                 investment-date: block-height,
                 expected-share: (/ (* investment-amount u10000) (get funding-goal mission))
               })
    )
    
    ;; Update mission funding
    (map-set mission-investments mission-id (merge mission {
      current-funding: (+ (get current-funding mission) investment-amount),
      investor-count: (if (is-none existing-position) (+ (get investor-count mission) u1) (get investor-count mission))
    }))
    
    ;; Update user stats
    (update-entrepreneur-stats tx-sender u0 u0 u0 u1 investment-amount)
    
    ;; Update revenue
    (var-set total-revenue (+ (var-get total-revenue) investment-amount))
    (var-set contract-balance (+ (var-get contract-balance) investment-amount))
    
    (ok true)
  )
)

;; Private Functions

;; Update entrepreneur statistics
(define-private (update-entrepreneur-stats (user principal) (facilities uint) (claims uint) 
                                          (bookings uint) (missions uint) (invested uint))
  (let (
    (current-stats (default-to 
      { facilities-owned: u0, mining-claims: u0, tourism-bookings: u0, 
        missions-funded: u0, total-invested: u0, reputation-score: u1000, 
        safety-violations: u0, member-since: block-height }
      (map-get? space-entrepreneurs user)
    ))
  )
    (map-set space-entrepreneurs user {
      facilities-owned: (+ (get facilities-owned current-stats) facilities),
      mining-claims: (+ (get mining-claims current-stats) claims),
      tourism-bookings: (+ (get tourism-bookings current-stats) bookings),
      missions-funded: (+ (get missions-funded current-stats) missions),
      total-invested: (+ (get total-invested current-stats) invested),
      reputation-score: (get reputation-score current-stats),
      safety-violations: (get safety-violations current-stats),
      member-since: (get member-since current-stats)
    })
  )
)

;; Check for existing mining claim
(define-private (get-existing-claim (asteroid (string-ascii 32)))
  ;; Simplified check - in production would iterate through all claims
  none
)

;; Get tourism base cost by type
(define-private (get-tourism-base-cost (tour-type (string-ascii 32)))
  (if (is-eq tour-type "suborbital")
    u500000
    (if (is-eq tour-type "orbital")
      BASE_TOURISM_COST
      (if (is-eq tour-type "lunar")
        (* BASE_TOURISM_COST u10)
        (* BASE_TOURISM_COST u50) ;; Mars expedition
      )
    )
  )
)

;; Calculate mission risk score
(define-private (calculate-mission-risk (mission-type (string-ascii 32)) (duration uint) (funding-goal uint))
  (let (
    (base-risk (if (is-eq mission-type "mining") u300
                  (if (is-eq mission-type "tourism") u200
                     (if (is-eq mission-type "manufacturing") u100 u400))))
    (duration-risk (/ duration u10))
    (funding-risk (/ funding-goal u1000000))
  )
    (+ base-risk duration-risk funding-risk)
  )
)

;; Read-Only Functions

;; Get facility details
(define-read-only (get-facility (facility-id uint))
  (map-get? orbital-facilities facility-id)
)

;; Get facility availability
(define-read-only (get-facility-availability (facility-id uint))
  (match (map-get? orbital-facilities facility-id)
    facility (ok (is-eq (get status facility) STATUS_AVAILABLE))
    ERR_INVALID_FACILITY
  )
)

;; Get mining claim details
(define-read-only (get-mining-claim (claim-id uint))
  (map-get? mining-claims claim-id)
)

;; Get tourism booking details
(define-read-only (get-tourism-booking (booking-id uint))
  (map-get? tourism-bookings booking-id)
)

;; Calculate tourism cost estimation
(define-read-only (calculate-tourism-cost (tour-type (string-ascii 32)) (passenger-count uint))
  (let (
    (base-cost (get-tourism-base-cost tour-type))
  )
    (ok (* base-cost passenger-count))
  )
)

;; Get mission investment details
(define-read-only (get-mission-investment (mission-id uint))
  (map-get? mission-investments mission-id)
)

;; Get investor position
(define-read-only (get-investor-position (mission-id uint) (investor principal))
  (map-get? investor-positions { mission-id: mission-id, investor: investor })
)

;; Get user space entrepreneur stats
(define-read-only (get-entrepreneur-stats (user principal))
  (map-get? space-entrepreneurs user)
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  (ok {
    total-facilities: (var-get facility-counter),
    total-mining-claims: (var-get mining-claim-counter),
    total-tourism-bookings: (var-get tourism-booking-counter),
    total-missions: (var-get mission-counter),
    total-revenue: (var-get total-revenue),
    contract-balance: (var-get contract-balance)
  })
)

;; Get supply chain shipment status
(define-read-only (get-supply-chain-status (shipment-id uint))
  (map-get? supply-shipments shipment-id)
)

;; Calculate facility booking cost
(define-read-only (calculate-facility-cost (facility-id uint) (duration uint))
  (match (map-get? orbital-facilities facility-id)
    facility (ok (* (get hourly-rate facility) duration))
    ERR_INVALID_FACILITY
  )
)
