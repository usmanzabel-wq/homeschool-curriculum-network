;; Homeschool Curriculum Network Platform
;; A decentralized platform for token-gated educational content access

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-expired (err u104))
(define-constant err-invalid-tier (err u105))
(define-constant err-insufficient-payment (err u106))
(define-constant err-not-approved (err u107))
(define-constant err-invalid-params (err u108))
(define-constant err-paused (err u109))

;; Subscription tier levels
(define-constant tier-basic u1)
(define-constant tier-standard u2)
(define-constant tier-premium u3)

;; Subject categories
(define-constant subject-math u1)
(define-constant subject-science u2)
(define-constant subject-literature u3)
(define-constant subject-history u4)
(define-constant subject-arts u5)
(define-constant subject-languages u6)

;; Data Variables
(define-data-var platform-paused bool false)
(define-data-var platform-fee-percentage uint u10)
(define-data-var total-subscribers uint u0)
(define-data-var total-providers uint u0)
(define-data-var total-curriculum-modules uint u0)
(define-data-var subscription-id-nonce uint u0)
(define-data-var curriculum-id-nonce uint u0)

;; Subscription pricing by tier (in microSTX)
(define-data-var tier-basic-price uint u100000000)
(define-data-var tier-standard-price uint u250000000)
(define-data-var tier-premium-price uint u500000000)

;; Data Maps

;; Subscriber information
(define-map subscribers
  principal
  {
    family-name: (string-ascii 50),
    children-count: uint,
    joined-at: uint,
    total-spent: uint,
    active: bool
  }
)

;; Active subscriptions
(define-map active-subscriptions
  principal
  {
    subscription-id: uint,
    tier: uint,
    started-at: uint,
    expires-at: uint,
    auto-renew: bool,
    total-paid: uint
  }
)

;; Content providers
(define-map content-providers
  principal
  {
    provider-name: (string-ascii 50),
    registered-at: uint,
    total-earnings: uint,
    modules-created: uint,
    verified: bool,
    active: bool
  }
)

;; Curriculum modules
(define-map curriculum-modules
  uint
  {
    provider: principal,
    title: (string-ascii 100),
    subject: uint,
    grade-level: uint,
    required-tier: uint,
    created-at: uint,
    approved: bool,
    active: bool,
    access-count: uint
  }
)

;; Module access tracking
(define-map module-access-log
  {subscriber: principal, module-id: uint}
  {
    first-accessed: uint,
    last-accessed: uint,
    access-count: uint
  }
)

;; Provider earnings tracking
(define-map provider-earnings
  {provider: principal, month: uint}
  uint
)

;; Subscriber history
(define-map subscription-history
  {subscriber: principal, subscription-id: uint}
  {
    tier: uint,
    started-at: uint,
    ended-at: uint,
    amount-paid: uint
  }
)

;; Read-only functions

(define-read-only (is-platform-paused)
  (var-get platform-paused)
)

(define-read-only (get-platform-fee)
  (var-get platform-fee-percentage)
)

(define-read-only (get-subscriber-info (subscriber principal))
  (map-get? subscribers subscriber)
)

(define-read-only (get-active-subscription (subscriber principal))
  (map-get? active-subscriptions subscriber)
)

(define-read-only (get-provider-info (provider principal))
  (map-get? content-providers provider)
)

(define-read-only (get-curriculum-module (module-id uint))
  (map-get? curriculum-modules module-id)
)

(define-read-only (get-tier-price (tier uint))
  (if (is-eq tier tier-basic)
    (ok (var-get tier-basic-price))
    (if (is-eq tier tier-standard)
      (ok (var-get tier-standard-price))
      (if (is-eq tier tier-premium)
        (ok (var-get tier-premium-price))
        err-invalid-tier
      )
    )
  )
)

(define-read-only (has-active-subscription (subscriber principal))
  (match (map-get? active-subscriptions subscriber)
    subscription (> (get expires-at subscription) stacks-block-height)
    false
  )
)

(define-read-only (can-access-module (subscriber principal) (module-id uint))
  (let
    (
      (subscription (map-get? active-subscriptions subscriber))
      (module (map-get? curriculum-modules module-id))
    )
    (match subscription
      sub-data
        (match module
          mod-data
            (and
              (>= (get tier sub-data) (get required-tier mod-data))
              (> (get expires-at sub-data) stacks-block-height)
              (get approved mod-data)
              (get active mod-data)
            )
          false
        )
      false
    )
  )
)

(define-read-only (get-platform-statistics)
  (ok {
    total-subscribers: (var-get total-subscribers),
    total-providers: (var-get total-providers),
    total-modules: (var-get total-curriculum-modules),
    platform-fee: (var-get platform-fee-percentage),
    paused: (var-get platform-paused)
  })
)

(define-read-only (get-module-access-stats (subscriber principal) (module-id uint))
  (map-get? module-access-log {subscriber: subscriber, module-id: module-id})
)

(define-read-only (get-provider-monthly-earnings (provider principal) (month uint))
  (default-to u0 (map-get? provider-earnings {provider: provider, month: month}))
)

;; Public functions

;; Subscriber registration
(define-public (register-subscriber (family-name (string-ascii 50)) (children-count uint))
  (let
    (
      (subscriber tx-sender)
    )
    (asserts! (not (var-get platform-paused)) err-paused)
    (asserts! (is-none (map-get? subscribers subscriber)) err-already-exists)
    (asserts! (> (len family-name) u0) err-invalid-params)
    (asserts! (> children-count u0) err-invalid-params)
    
    (map-set subscribers
      subscriber
      {
        family-name: family-name,
        children-count: children-count,
        joined-at: stacks-block-height,
        total-spent: u0,
        active: true
      }
    )
    (var-set total-subscribers (+ (var-get total-subscribers) u1))
    (ok true)
  )
)

;; Purchase subscription
(define-public (purchase-subscription (tier uint) (duration-blocks uint) (auto-renew bool))
  (let
    (
      (subscriber tx-sender)
      (tier-price (unwrap! (get-tier-price tier) err-invalid-tier))
      (subscriber-data (unwrap! (map-get? subscribers subscriber) err-not-found))
      (subscription-cost tier-price)
      (subscription-id (var-get subscription-id-nonce))
    )
    (asserts! (not (var-get platform-paused)) err-paused)
    (asserts! (get active subscriber-data) err-unauthorized)
    (asserts! (>= duration-blocks u1) err-invalid-params)
    
    ;; Transfer payment
    (try! (stx-transfer? subscription-cost subscriber contract-owner))
    
    ;; Update or create subscription
    (map-set active-subscriptions
      subscriber
      {
        subscription-id: subscription-id,
        tier: tier,
        started-at: stacks-block-height,
        expires-at: (+ stacks-block-height duration-blocks),
        auto-renew: auto-renew,
        total-paid: subscription-cost
      }
    )
    
    ;; Record in history
    (map-set subscription-history
      {subscriber: subscriber, subscription-id: subscription-id}
      {
        tier: tier,
        started-at: stacks-block-height,
        ended-at: (+ stacks-block-height duration-blocks),
        amount-paid: subscription-cost
      }
    )
    
    ;; Update subscriber stats
    (map-set subscribers
      subscriber
      (merge subscriber-data {total-spent: (+ (get total-spent subscriber-data) subscription-cost)})
    )
    
    (var-set subscription-id-nonce (+ subscription-id u1))
    (ok subscription-id)
  )
)

;; Renew subscription
(define-public (renew-subscription (additional-duration uint))
  (let
    (
      (subscriber tx-sender)
      (current-sub (unwrap! (map-get? active-subscriptions subscriber) err-not-found))
      (tier-price (unwrap! (get-tier-price (get tier current-sub)) err-invalid-tier))
      (subscriber-data (unwrap! (map-get? subscribers subscriber) err-not-found))
    )
    (asserts! (not (var-get platform-paused)) err-paused)
    (asserts! (>= additional-duration u1) err-invalid-params)
    
    ;; Transfer payment
    (try! (stx-transfer? tier-price subscriber contract-owner))
    
    ;; Extend subscription
    (map-set active-subscriptions
      subscriber
      (merge current-sub {
        expires-at: (+ (get expires-at current-sub) additional-duration),
        total-paid: (+ (get total-paid current-sub) tier-price)
      })
    )
    
    ;; Update subscriber total spent
    (map-set subscribers
      subscriber
      (merge subscriber-data {total-spent: (+ (get total-spent subscriber-data) tier-price)})
    )
    
    (ok true)
  )
)

;; Register as content provider
(define-public (register-provider (provider-name (string-ascii 50)))
  (let
    (
      (provider tx-sender)
    )
    (asserts! (not (var-get platform-paused)) err-paused)
    (asserts! (is-none (map-get? content-providers provider)) err-already-exists)
    (asserts! (> (len provider-name) u0) err-invalid-params)
    
    (map-set content-providers
      provider
      {
        provider-name: provider-name,
        registered-at: stacks-block-height,
        total-earnings: u0,
        modules-created: u0,
        verified: false,
        active: true
      }
    )
    (var-set total-providers (+ (var-get total-providers) u1))
    (ok true)
  )
)

;; Create curriculum module
(define-public (create-curriculum-module 
  (title (string-ascii 100))
  (subject uint)
  (grade-level uint)
  (required-tier uint)
)
  (let
    (
      (provider tx-sender)
      (provider-data (unwrap! (map-get? content-providers provider) err-not-found))
      (module-id (var-get curriculum-id-nonce))
    )
    (asserts! (not (var-get platform-paused)) err-paused)
    (asserts! (get active provider-data) err-unauthorized)
    (asserts! (> (len title) u0) err-invalid-params)
    (asserts! (<= grade-level u12) err-invalid-params)
    (asserts! (and (>= required-tier tier-basic) (<= required-tier tier-premium)) err-invalid-tier)
    
    (map-set curriculum-modules
      module-id
      {
        provider: provider,
        title: title,
        subject: subject,
        grade-level: grade-level,
        required-tier: required-tier,
        created-at: stacks-block-height,
        approved: false,
        active: true,
        access-count: u0
      }
    )
    
    ;; Update provider stats
    (map-set content-providers
      provider
      (merge provider-data {modules-created: (+ (get modules-created provider-data) u1)})
    )
    
    (var-set curriculum-id-nonce (+ module-id u1))
    (var-set total-curriculum-modules (+ (var-get total-curriculum-modules) u1))
    (ok module-id)
  )
)

;; Access curriculum module
(define-public (access-module (module-id uint))
  (let
    (
      (subscriber tx-sender)
      (module-data (unwrap! (map-get? curriculum-modules module-id) err-not-found))
      (access-log (map-get? module-access-log {subscriber: subscriber, module-id: module-id}))
    )
    (asserts! (not (var-get platform-paused)) err-paused)
    (asserts! (can-access-module subscriber module-id) err-unauthorized)
    
    ;; Update access log
    (match access-log
      existing-log
        (map-set module-access-log
          {subscriber: subscriber, module-id: module-id}
          {
            first-accessed: (get first-accessed existing-log),
            last-accessed: stacks-block-height,
            access-count: (+ (get access-count existing-log) u1)
          }
        )
      (map-set module-access-log
        {subscriber: subscriber, module-id: module-id}
        {
          first-accessed: stacks-block-height,
          last-accessed: stacks-block-height,
          access-count: u1
        }
      )
    )
    
    ;; Update module access count
    (map-set curriculum-modules
      module-id
      (merge module-data {access-count: (+ (get access-count module-data) u1)})
    )
    
    (ok true)
  )
)

;; Update subscription tier
(define-public (upgrade-subscription (new-tier uint))
  (let
    (
      (subscriber tx-sender)
      (current-sub (unwrap! (map-get? active-subscriptions subscriber) err-not-found))
      (current-tier (get tier current-sub))
    )
    (asserts! (not (var-get platform-paused)) err-paused)
    (asserts! (> (get expires-at current-sub) stacks-block-height) err-expired)
    (asserts! (> new-tier current-tier) err-invalid-tier)
    
    (map-set active-subscriptions
      subscriber
      (merge current-sub {tier: new-tier})
    )
    (ok true)
  )
)

;; Admin functions

(define-public (approve-curriculum-module (module-id uint))
  (let
    (
      (module-data (unwrap! (map-get? curriculum-modules module-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set curriculum-modules
      module-id
      (merge module-data {approved: true})
    )
    (ok true)
  )
)

(define-public (verify-provider (provider principal))
  (let
    (
      (provider-data (unwrap! (map-get? content-providers provider) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set content-providers
      provider
      (merge provider-data {verified: true})
    )
    (ok true)
  )
)

(define-public (set-tier-pricing (tier uint) (new-price uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-price u0) err-invalid-params)
    
    (if (is-eq tier tier-basic)
      (var-set tier-basic-price new-price)
      (if (is-eq tier tier-standard)
        (var-set tier-standard-price new-price)
        (if (is-eq tier tier-premium)
          (var-set tier-premium-price new-price)
          (asserts! false err-invalid-tier)
        )
      )
    )
    (ok true)
  )
)

(define-public (set-platform-fee (new-fee-percentage uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee-percentage u100) err-invalid-params)
    (var-set platform-fee-percentage new-fee-percentage)
    (ok true)
  )
)

(define-public (toggle-platform-pause)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set platform-paused (not (var-get platform-paused)))
    (ok (var-get platform-paused))
  )
)

(define-public (deactivate-subscriber (subscriber principal))
  (let
    (
      (subscriber-data (unwrap! (map-get? subscribers subscriber) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set subscribers
      subscriber
      (merge subscriber-data {active: false})
    )
    (ok true)
  )
)

(define-public (deactivate-provider (provider principal))
  (let
    (
      (provider-data (unwrap! (map-get? content-providers provider) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set content-providers
      provider
      (merge provider-data {active: false})
    )
    (ok true)
  )
)

(define-public (deactivate-module (module-id uint))
  (let
    (
      (module-data (unwrap! (map-get? curriculum-modules module-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set curriculum-modules
      module-id
      (merge module-data {active: false})
    )
    (ok true)
  )
)

;; title: curriculum-platform
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

