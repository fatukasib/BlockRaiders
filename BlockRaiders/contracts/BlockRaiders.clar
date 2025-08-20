;; BlockRaiders Smart Contract
;; Epic crypto-powered treasure hunting expeditions where raiders compete for legendary STX rewards
;; Raid = Adventure, Journey of Discovery, Treasure Hunt

;; ===========================================
;; BLOCKRAIDERS CONSTANTS
;; ===========================================

(define-constant quest-master tx-sender)
(define-constant err-master-only (err u100))
(define-constant err-raid-not-found (err u101))
(define-constant err-already-enrolled (err u102))
(define-constant err-raid-completed (err u103))
(define-constant err-insufficient-tribute (err u104))
(define-constant err-raid-not-finished (err u105))
(define-constant err-invalid-raid (err u106))
(define-constant err-no-treasures-to-claim (err u107))
;; Constants for additional raid errors
(define-constant err-invalid-dungeon (err u400))
(define-constant err-invalid-solution-path (err u401))
(define-constant err-invalid-raid-duration (err u402))
(define-constant err-empty-solution-path (err u403))
(define-constant err-already-evaluated (err u404))
(define-constant err-performance-already-assessed (err u405))
(define-constant err-invalid-tribute-amount (err u406))
(define-constant err-insufficient-treasure-vault (err u407))

;; ===========================================
;; BLOCKRAIDERS VARIABLES
;; ===========================================

(define-data-var next-raid-id uint u1)
(define-data-var tribute-fee uint u1000000) ;; 1 STX tribute fee in microSTX
(define-data-var treasure-vault uint u0)

;; ===========================================
;; BLOCKRAIDERS MAPS
;; ===========================================

(define-map blockraiders-expeditions 
  { raid-id: uint }
  {
    dungeon-riddle: (string-ascii 200),
    optimal-solution-path: (string-ascii 100),
    dungeon-keeper: principal,
    expedition-start-block: uint,
    treasure-found-block: uint,
    treasure-pool: uint,
    enrolled-raiders: uint,
    victorious-raiders: uint,
    is-finished: bool,
    is-evaluated: bool
  }
)

(define-map raider-attempts
  { raid-id: uint, raider: principal }
  { 
    solution-path: (string-ascii 100),
    enrolled-at: uint,
    is-victor: (optional bool),
    treasures-claimed: bool
  }
)

(define-map raid-legends
  { raid-id: uint }
  { 
    victors: (list 100 principal),
    treasures-per-victor: uint
  }
)

(define-map raider-legends
  { raider: principal }
  {
    raids-attempted: uint,
    raids-conquered: uint,
    total-treasures: uint,
    victory-streak: uint,
    legendary-streak: uint
  }
)

;; ===========================================
;; BLOCKRAIDERS READ-ONLY FUNCTIONS
;; ===========================================

(define-read-only (get-blockraiders-expedition (raid-id uint))
  (map-get? blockraiders-expeditions { raid-id: raid-id })
)

(define-read-only (get-raid-info (raid-id uint))
  (match (get-blockraiders-expedition raid-id)
    raid-data (some {
      dungeon-riddle: (get dungeon-riddle raid-data),
      dungeon-keeper: (get dungeon-keeper raid-data),
      treasure-found-block: (get treasure-found-block raid-data),
      treasure-pool: (get treasure-pool raid-data),
      enrolled-raiders: (get enrolled-raiders raid-data),
      is-finished: (get is-finished raid-data)
    })
    none
  )
)

(define-read-only (get-raider-attempt (raid-id uint) (raider principal))
  (map-get? raider-attempts { raid-id: raid-id, raider: raider })
)

(define-read-only (get-raid-legends (raid-id uint))
  (map-get? raid-legends { raid-id: raid-id })
)

(define-read-only (get-raider-legend (raider principal))
  (default-to 
    { raids-attempted: u0, raids-conquered: u0, total-treasures: u0, victory-streak: u0, legendary-streak: u0 }
    (map-get? raider-legends { raider: raider })
  )
)

(define-read-only (get-current-raid-id)
  (- (var-get next-raid-id) u1)
)

(define-read-only (get-next-raid-id)
  (var-get next-raid-id)
)

(define-read-only (get-tribute-fee)
  (var-get tribute-fee)
)

(define-read-only (get-treasure-vault)
  (stx-get-balance (as-contract tx-sender))
)

(define-read-only (is-raid-active (raid-id uint))
  (match (get-blockraiders-expedition raid-id)
    raid-data (and 
      (>= stacks-block-height (get expedition-start-block raid-data))
      (< stacks-block-height (get treasure-found-block raid-data))
      (not (get is-finished raid-data))
    )
    false
  )
)

(define-read-only (can-claim-treasures (raid-id uint) (raider principal))
  (match (get-raider-attempt raid-id raider)
    attempt-data (and
      (is-some (get is-victor attempt-data))
      (is-eq (unwrap-panic (get is-victor attempt-data)) true)
      (not (get treasures-claimed attempt-data))
    )
    false
  )
)

;; ===========================================
;; BLOCKRAIDERS PRIVATE FUNCTIONS
;; ===========================================

(define-private (update-raider-legend (raider principal) (conquered bool) (treasures uint))
  (let ((current-legend (get-raider-legend raider)))
    (let ((new-streak (if conquered (+ (get victory-streak current-legend) u1) u0)))
      (map-set raider-legends
        { raider: raider }
        {
          raids-attempted: (+ (get raids-attempted current-legend) u1),
          raids-conquered: (if conquered (+ (get raids-conquered current-legend) u1) (get raids-conquered current-legend)),
          total-treasures: (+ (get total-treasures current-legend) treasures),
          victory-streak: new-streak,
          legendary-streak: (if (> new-streak (get legendary-streak current-legend)) 
                           new-streak 
                           (get legendary-streak current-legend))
        }
      )
    )
  )
)

(define-private (determine-raid-victors (raid-id uint))
  (match (get-blockraiders-expedition raid-id)
    raid-data (begin
      (map-set blockraiders-expeditions
        { raid-id: raid-id }
        (merge raid-data { is-evaluated: true })
      )
      true
    )
    false
  )
)

(define-private (solution-path-matches (path1 (string-ascii 100)) (path2 (string-ascii 100)))
  (is-eq path1 path2)
)

;; ===========================================
;; BLOCKRAIDERS PUBLIC FUNCTIONS
;; ===========================================

(define-public (create-blockraiders-expedition (dungeon-riddle (string-ascii 200)) (optimal-solution-path (string-ascii 100)) (raid-duration-blocks uint))
  (let ((raid-id (var-get next-raid-id)))
    (asserts! (> raid-duration-blocks u0) err-invalid-raid-duration)
    (asserts! (> (len dungeon-riddle) u0) err-invalid-dungeon)
    (asserts! (> (len optimal-solution-path) u0) err-invalid-solution-path)
    
    ;; Dungeon keeper contributes initial treasure
    (try! (stx-transfer? (var-get tribute-fee) tx-sender (as-contract tx-sender)))
    
    ;; Create the expedition
    (map-set blockraiders-expeditions
      { raid-id: raid-id }
      {
        dungeon-riddle: dungeon-riddle,
        optimal-solution-path: optimal-solution-path,
        dungeon-keeper: tx-sender,
        expedition-start-block: stacks-block-height,
        treasure-found-block: (+ stacks-block-height raid-duration-blocks),
        treasure-pool: (var-get tribute-fee),
        enrolled-raiders: u0,
        victorious-raiders: u0,
        is-finished: false,
        is-evaluated: false
      }
    )
    
    ;; Increment raid counter
    (var-set next-raid-id (+ raid-id u1))
    
    (ok raid-id)
  )
)

(define-public (enroll-in-raid (raid-id uint) (solution-path (string-ascii 100)))
  (let ((raid-data (unwrap! (get-blockraiders-expedition raid-id) err-raid-not-found)))
    ;; Validate raid is active
    (asserts! (is-raid-active raid-id) err-raid-completed)
    (asserts! (is-none (get-raider-attempt raid-id tx-sender)) err-already-enrolled)
    (asserts! (> (len solution-path) u0) err-empty-solution-path)
    
    ;; Raider pays tribute fee
    (try! (stx-transfer? (var-get tribute-fee) tx-sender (as-contract tx-sender)))
    
    ;; Update raid treasure pool and raider count
    (map-set blockraiders-expeditions
      { raid-id: raid-id }
      (merge raid-data { 
        treasure-pool: (+ (get treasure-pool raid-data) (var-get tribute-fee)),
        enrolled-raiders: (+ (get enrolled-raiders raid-data) u1)
      })
    )
    
    ;; Record raider's attempt
    (map-set raider-attempts
      { raid-id: raid-id, raider: tx-sender }
      { 
        solution-path: solution-path, 
        enrolled-at: stacks-block-height,
        is-victor: none,
        treasures-claimed: false
      }
    )
    
    (ok true)
  )
)

(define-public (finish-blockraiders-expedition (raid-id uint))
  (let ((raid-data (unwrap! (get-blockraiders-expedition raid-id) err-raid-not-found)))
    (asserts! (>= stacks-block-height (get treasure-found-block raid-data)) err-raid-not-finished)
    (asserts! (not (get is-finished raid-data)) err-raid-completed)
    
    ;; Mark raid as finished
    (map-set blockraiders-expeditions
      { raid-id: raid-id }
      (merge raid-data { is-finished: true })
    )
    
    ;; Determine raid victors
    (determine-raid-victors raid-id)
    
    (ok true)
  )
)

(define-public (evaluate-blockraiders-expedition (raid-id uint))
  (let ((raid-data (unwrap! (get-blockraiders-expedition raid-id) err-raid-not-found)))
    (asserts! (get is-finished raid-data) err-raid-not-finished)
    (asserts! (not (get is-evaluated raid-data)) err-already-evaluated)
    
    (map-set blockraiders-expeditions
      { raid-id: raid-id }
      (merge raid-data { is-evaluated: true })
    )
    
    (ok true)
  )
)

(define-public (assess-raider-attempt (raid-id uint) (raider principal))
  (let (
    (raid-data (unwrap! (get-blockraiders-expedition raid-id) err-raid-not-found))
    (attempt-data (unwrap! (get-raider-attempt raid-id raider) err-raid-not-found))
  )
    (asserts! (get is-finished raid-data) err-raid-not-finished)
    (asserts! (is-none (get is-victor attempt-data)) err-performance-already-assessed)
    
    ;; Assess if attempt is victorious
    (let ((is-victor (solution-path-matches (get solution-path attempt-data) (get optimal-solution-path raid-data))))
      ;; Update attempt record with victor status
      (map-set raider-attempts
        { raid-id: raid-id, raider: raider }
        (merge attempt-data { is-victor: (some is-victor) })
      )
      
      ;; Update raider legend
      (update-raider-legend raider is-victor u0)
      
      (ok is-victor)
    )
  )
)

(define-public (claim-treasures (raid-id uint))
  (let (
    (raid-data (unwrap! (get-blockraiders-expedition raid-id) err-raid-not-found))
    (attempt-data (unwrap! (get-raider-attempt raid-id tx-sender) err-raid-not-found))
  )
    (asserts! (get is-evaluated raid-data) err-raid-not-finished)
    (asserts! (can-claim-treasures raid-id tx-sender) err-no-treasures-to-claim)
    
    ;; Calculate treasure amount
    (let (
      (total-treasure (get treasure-pool raid-data))
      (raiders (get enrolled-raiders raid-data))
      (treasure-amount (if (> raiders u0) (/ total-treasure u2) u0))
    )
      
      ;; Transfer treasures to victor
      (try! (as-contract (stx-transfer? treasure-amount tx-sender tx-sender)))
      
      ;; Mark treasures as claimed
      (map-set raider-attempts
        { raid-id: raid-id, raider: tx-sender }
        (merge attempt-data { treasures-claimed: true })
      )
      
      ;; Update raider legend with treasures
      (let ((current-legend (get-raider-legend tx-sender)))
        (map-set raider-legends
          { raider: tx-sender }
          (merge current-legend { 
            total-treasures: (+ (get total-treasures current-legend) treasure-amount) 
          })
        )
      )
      
      (ok treasure-amount)
    )
  )
)

;; ===========================================
;; QUEST MASTER FUNCTIONS
;; ===========================================

(define-public (set-tribute-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender quest-master) err-master-only)
    (asserts! (> new-fee u0) err-invalid-tribute-amount)
    (var-set tribute-fee new-fee)
    (ok true)
  )
)

(define-public (emergency-finish-raid (raid-id uint))
  (begin
    (asserts! (is-eq tx-sender quest-master) err-master-only)
    (asserts! (> raid-id u0) err-raid-not-found)
    (asserts! (<= raid-id (get-current-raid-id)) err-raid-not-found)
    (match (get-blockraiders-expedition raid-id)
      raid-data (begin
        (map-set blockraiders-expeditions
          { raid-id: raid-id }
          (merge raid-data { is-finished: true, is-evaluated: true })
        )
        (ok true)
      )
      err-raid-not-found
    )
  )
)

(define-public (withdraw-treasure-vault (amount uint))
  (begin
    (asserts! (is-eq tx-sender quest-master) err-master-only)
    (let ((current-vault (stx-get-balance (as-contract tx-sender))))
      (asserts! (<= amount current-vault) err-insufficient-treasure-vault)
      (try! (as-contract (stx-transfer? amount tx-sender quest-master)))
      (ok amount)
    )
  )
)