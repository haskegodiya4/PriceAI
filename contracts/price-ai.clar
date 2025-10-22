;; PriceAI - AI-Based Real Estate Pricing Smart Contract
;; This contract enables tokenization of verified AI-generated real estate price predictions

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-OWNER (err u100))
(define-constant ERR-PROPERTY-NOT-FOUND (err u101))
(define-constant ERR-PREDICTION-NOT-FOUND (err u102))
(define-constant ERR-TOKEN-NOT-FOUND (err u103))
(define-constant ERR-INSUFFICIENT-BALANCE (err u104))
(define-constant ERR-INVALID-AMOUNT (err u105))
(define-constant ERR-ALREADY-EXISTS (err u106))
(define-constant ERR-UNAUTHORIZED (err u107))
(define-constant ERR-INVALID-CONFIDENCE (err u108))
(define-constant ERR-INVALID-PRICE (err u109))
(define-constant ERR-PREDICTION-ALREADY-TOKENIZED (err u110))
(define-constant ERR-TOKEN-NOT-FOR-SALE (err u111))

;; Data Variables
(define-data-var next-property-id uint u1)
(define-data-var next-prediction-id uint u1)
(define-data-var next-token-id uint u1)
(define-data-var total-predictions uint u0)
(define-data-var total-verified uint u0)
(define-data-var platform-fee-rate uint u250) ;; 2.5% in basis points

;; Data Maps

;; Property information
(define-map properties
  { property-id: uint }
  {
    owner: principal,
    address: (string-ascii 100),
    square-feet: uint,
    bedrooms: uint,
    bathrooms: uint,
    property-type: (string-ascii 50),
    created-at: uint,
    last-updated: uint,
    verified: bool
  }
)

;; Price predictions
(define-map predictions
  { prediction-id: uint }
  {
    property-id: uint,
    predictor: principal,
    predicted-price: uint,
    confidence-score: uint, ;; 0-100
    model-version: (string-ascii 50),
    created-at: uint,
    actual-price: (optional uint),
    verified: bool,
    accuracy-score: (optional uint),
    tokenized: bool
  }
)

;; Prediction tokens (PPTs)
(define-map prediction-tokens
  { token-id: uint }
  {
    prediction-id: uint,
    owner: principal,
    created-at: uint,
    for-sale: bool,
    sale-price: (optional uint)
  }
)

;; Predictor profiles and reputation
(define-map predictors
  { predictor: principal }
  {
    total-predictions: uint,
    correct-predictions: uint,
    accuracy-rate: uint, ;; 0-10000 (basis points)
    reputation-score: uint,
    total-earnings: uint,
    joined-at: uint
  }
)

;; Token balances for PPT trading
(define-map token-balances
  { owner: principal, token-id: uint }
  { balance: uint }
)

;; Property ownership verification
(define-map property-owners
  { owner: principal, property-id: uint }
  { authorized: bool }
)

;; Read-only functions

(define-read-only (get-property (property-id uint))
  (map-get? properties { property-id: property-id })
)

(define-read-only (get-prediction (prediction-id uint))
  (map-get? predictions { prediction-id: prediction-id })
)

(define-read-only (get-prediction-token (token-id uint))
  (map-get? prediction-tokens { token-id: token-id })
)

(define-read-only (get-predictor (predictor principal))
  (default-to
    {
      total-predictions: u0,
      correct-predictions: u0,
      accuracy-rate: u0,
      reputation-score: u0,
      total-earnings: u0,
      joined-at: u0
    }
    (map-get? predictors { predictor: predictor })
  )
)

(define-read-only (get-token-balance (owner principal) (token-id uint))
  (default-to u0
    (get balance (map-get? token-balances { owner: owner, token-id: token-id }))
  )
)

(define-read-only (get-contract-stats)
  {
    total-properties: (- (var-get next-property-id) u1),
    total-predictions: (var-get total-predictions),
    total-verified: (var-get total-verified),
    platform-fee-rate: (var-get platform-fee-rate)
  }
)

;; Private functions

(define-private (is-property-owner (property-id uint) (caller principal))
  (match (get-property property-id)
    property-data (is-eq (get owner property-data) caller)
    false
  )
)

(define-private (update-predictor-stats (predictor principal) (correct bool))
  (let (
    (current-stats (get-predictor predictor))
    (new-total (+ (get total-predictions current-stats) u1))
    (new-correct (if correct 
                    (+ (get correct-predictions current-stats) u1)
                    (get correct-predictions current-stats)))
    (new-accuracy (if (> new-total u0)
                     (/ (* new-correct u10000) new-total)
                     u0))
    (new-reputation (calculate-reputation-score new-accuracy new-total))
  )
    (map-set predictors
      { predictor: predictor }
      {
        total-predictions: new-total,
        correct-predictions: new-correct,
        accuracy-rate: new-accuracy,
        reputation-score: new-reputation,
        total-earnings: (get total-earnings current-stats),
        joined-at: (if (is-eq (get joined-at current-stats) u0) 
                      stacks-block-height 
                      (get joined-at current-stats))
      }
    )
  )
)

(define-private (calculate-reputation-score (accuracy uint) (prediction-count uint))
  (let (
    (base-score accuracy)
    (volume-bonus (if (>= prediction-count u100) u1000 
                     (if (>= prediction-count u50) u500
                        (if (>= prediction-count u10) u200 u0))))
  )
    (+ base-score volume-bonus)
  )
)

(define-private (calculate-accuracy (predicted uint) (actual uint))
  (let (
    (difference (if (>= predicted actual) 
                   (- predicted actual) 
                   (- actual predicted)))
    (percentage-diff (/ (* difference u10000) actual))
  )
    (if (<= percentage-diff u500) u10000  ;; 95%+ accuracy if within 5%
        (if (<= percentage-diff u1000) u9000 ;; 90% accuracy if within 10%
            (if (<= percentage-diff u1500) u8000 ;; 80% accuracy if within 15%
                (if (<= percentage-diff u2000) u7000 ;; 70% accuracy if within 20%
                    u5000)))) ;; 50% accuracy otherwise
  )
)

;; Public functions

;; Register a new property
(define-public (register-property 
                (address (string-ascii 100))
                (square-feet uint)
                (bedrooms uint)
                (bathrooms uint)
                (property-type (string-ascii 50)))
  (let (
    (property-id (var-get next-property-id))
  )
    (asserts! (> square-feet u0) ERR-INVALID-AMOUNT)
    (asserts! (> bedrooms u0) ERR-INVALID-AMOUNT)
    (asserts! (> bathrooms u0) ERR-INVALID-AMOUNT)
    
    (map-set properties
      { property-id: property-id }
      {
        owner: tx-sender,
        address: address,
        square-feet: square-feet,
        bedrooms: bedrooms,
        bathrooms: bathrooms,
        property-type: property-type,
        created-at: stacks-block-height,
        last-updated: stacks-block-height,
        verified: false
      }
    )
    
    (map-set property-owners
      { owner: tx-sender, property-id: property-id }
      { authorized: true }
    )
    
    (var-set next-property-id (+ property-id u1))
    (ok property-id)
  )
)

;; Submit an AI-generated price prediction
(define-public (submit-prediction
                (property-id uint)
                (predicted-price uint)
                (confidence-score uint)
                (model-version (string-ascii 50)))
  (let (
    (prediction-id (var-get next-prediction-id))
  )
    (asserts! (is-some (get-property property-id)) ERR-PROPERTY-NOT-FOUND)
    (asserts! (> predicted-price u0) ERR-INVALID-PRICE)
    (asserts! (and (>= confidence-score u0) (<= confidence-score u100)) ERR-INVALID-CONFIDENCE)
    
    (map-set predictions
      { prediction-id: prediction-id }
      {
        property-id: property-id,
        predictor: tx-sender,
        predicted-price: predicted-price,
        confidence-score: confidence-score,
        model-version: model-version,
        created-at: stacks-block-height,
        actual-price: none,
        verified: false,
        accuracy-score: none,
        tokenized: false
      }
    )
    
    (var-set next-prediction-id (+ prediction-id u1))
    (var-set total-predictions (+ (var-get total-predictions) u1))
    
    ;; Initialize predictor if first prediction
    (if (is-eq (get total-predictions (get-predictor tx-sender)) u0)
        (update-predictor-stats tx-sender false)
        true)
    
    (ok prediction-id)
  )
)

;; Tokenize a price prediction into a tradeable PPT
(define-public (tokenize-prediction (prediction-id uint))
  (let (
    (token-id (var-get next-token-id))
  )
    (match (get-prediction prediction-id)
      prediction-data
      (begin
        (asserts! (is-eq (get predictor prediction-data) tx-sender) ERR-UNAUTHORIZED)
        (asserts! (not (get tokenized prediction-data)) ERR-PREDICTION-ALREADY-TOKENIZED)
        
        ;; Update prediction to mark as tokenized
        (map-set predictions
          { prediction-id: prediction-id }
          (merge prediction-data { tokenized: true })
        )
        
        ;; Create the token
        (map-set prediction-tokens
          { token-id: token-id }
          {
            prediction-id: prediction-id,
            owner: tx-sender,
            created-at: stacks-block-height,
            for-sale: false,
            sale-price: none
          }
        )
        
        ;; Set initial balance
        (map-set token-balances
          { owner: tx-sender, token-id: token-id }
          { balance: u1 }
        )
        
        (var-set next-token-id (+ token-id u1))
        (ok token-id)
      )
      ERR-PREDICTION-NOT-FOUND
    )
  )
)

;; Verify a prediction with actual sale price
(define-public (verify-prediction (prediction-id uint) (actual-price uint))
  (match (get-prediction prediction-id)
    prediction-data
    (let (
      (property-id (get property-id prediction-data))
    )
      (asserts! (is-property-owner property-id tx-sender) ERR-UNAUTHORIZED)
      (asserts! (> actual-price u0) ERR-INVALID-PRICE)
      (asserts! (not (get verified prediction-data)) ERR-ALREADY-EXISTS)
      
      (let (
        (predicted-price (get predicted-price prediction-data))
        (accuracy (calculate-accuracy predicted-price actual-price))
        (is-accurate (>= accuracy u8000)) ;; Consider accurate if 80%+
      )
        ;; Update prediction with verification
        (map-set predictions
          { prediction-id: prediction-id }
          (merge prediction-data {
            actual-price: (some actual-price),
            verified: true,
            accuracy-score: (some accuracy)
          })
        )
        
        ;; Update predictor stats
        (update-predictor-stats (get predictor prediction-data) is-accurate)
        
        ;; Update global stats
        (var-set total-verified (+ (var-get total-verified) u1))
        
        (ok { accuracy: accuracy, correct: is-accurate })
      )
    )
    ERR-PREDICTION-NOT-FOUND
  )
)

;; Transfer prediction token to another user
(define-public (transfer-token (token-id uint) (recipient principal))
  (match (get-prediction-token token-id)
    token-data
    (let (
      (current-balance (get-token-balance tx-sender token-id))
    )
      (asserts! (is-eq (get owner token-data) tx-sender) ERR-UNAUTHORIZED)
      (asserts! (> current-balance u0) ERR-INSUFFICIENT-BALANCE)
      
      ;; Update token ownership
      (map-set prediction-tokens
        { token-id: token-id }
        (merge token-data { owner: recipient })
      )
      
      ;; Transfer balance
      (map-set token-balances
        { owner: tx-sender, token-id: token-id }
        { balance: u0 }
      )
      
      (map-set token-balances
        { owner: recipient, token-id: token-id }
        { balance: u1 }
      )
      
      (ok true)
    )
    ERR-TOKEN-NOT-FOUND
  )
)

;; List token for sale
(define-public (list-token-for-sale (token-id uint) (price uint))
  (match (get-prediction-token token-id)
    token-data
    (begin
      (asserts! (is-eq (get owner token-data) tx-sender) ERR-UNAUTHORIZED)
      (asserts! (> price u0) ERR-INVALID-PRICE)
      
      (map-set prediction-tokens
        { token-id: token-id }
        (merge token-data {
          for-sale: true,
          sale-price: (some price)
        })
      )
      
      (ok true)
    )
    ERR-TOKEN-NOT-FOUND
  )
)

;; Purchase a token that's listed for sale
(define-public (purchase-token (token-id uint))
  (match (get-prediction-token token-id)
    token-data
    (match (get sale-price token-data)
      sale-price
      (let (
        (seller (get owner token-data))
        (platform-fee (/ (* sale-price (var-get platform-fee-rate)) u10000))
        (seller-amount (- sale-price platform-fee))
      )
        (asserts! (get for-sale token-data) ERR-TOKEN-NOT-FOR-SALE)
        (asserts! (not (is-eq tx-sender seller)) ERR-UNAUTHORIZED)
        
        ;; Transfer STX payment
        (try! (stx-transfer? sale-price tx-sender seller))
        
        ;; Transfer token ownership
        (map-set prediction-tokens
          { token-id: token-id }
          {
            prediction-id: (get prediction-id token-data),
            owner: tx-sender,
            created-at: (get created-at token-data),
            for-sale: false,
            sale-price: none
          }
        )
        
        ;; Update balances
        (map-set token-balances
          { owner: seller, token-id: token-id }
          { balance: u0 }
        )
        
        (map-set token-balances
          { owner: tx-sender, token-id: token-id }
          { balance: u1 }
        )
        
        (ok true)
      )
      ERR-TOKEN-NOT-FOR-SALE
    )
    ERR-TOKEN-NOT-FOUND
  )
)

;; title: price-ai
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

