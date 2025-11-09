(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_USER_NOT_FOUND (err u101))
(define-constant ERR_INVALID_WASTE_TYPE (err u102))
(define-constant ERR_INVALID_AMOUNT (err u103))
(define-constant ERR_INSUFFICIENT_BALANCE (err u104))
(define-constant ERR_ALREADY_REGISTERED (err u105))
(define-constant ERR_INVALID_LOCATION (err u106))
(define-constant ERR_REPORT_NOT_FOUND (err u107))
(define-constant ERR_ALREADY_VERIFIED (err u108))
(define-constant ERR_NOT_VERIFIED (err u109))
(define-constant ERR_ALREADY_CLAIMED (err u110))
(define-constant ERR_BADGE_NOT_FOUND (err u111))
(define-constant ERR_BADGE_ALREADY_EARNED (err u112))
(define-constant ERR_MILESTONE_NOT_REACHED (err u113))

(define-fungible-token waste-token)

(define-data-var contract-owner (optional principal) none)
(define-data-var total-users uint u0)
(define-data-var total-waste-collected uint u0)
(define-data-var next-report-id uint u1)
(define-data-var reward-rate uint u10)
(define-data-var next-badge-id uint u1)
(define-data-var total-badges-earned uint u0)

(define-map users
    principal
    {
        registered: bool,
        total-reports: uint,
        total-rewards: uint,
        reputation-score: uint,
    }
)

(define-map waste-reports
    uint
    {
        reporter: principal,
        waste-type: (string-ascii 20),
        amount: uint,
        location: (string-ascii 50),
        timestamp: uint,
        verified: bool,
        reward-claimed: bool,
    }
)

(define-map waste-types
    (string-ascii 20)
    {
        multiplier: uint,
        active: bool,
    }
)

(define-map locations
    (string-ascii 50)
    {
        active: bool,
        total-reports: uint,
    }
)

(define-map verifiers
    principal
    bool
)

(define-map badges
    uint
    {
        name: (string-ascii 30),
        description: (string-ascii 100),
        milestone-type: (string-ascii 20),
        milestone-value: uint,
        bonus-reward: uint,
        active: bool,
    }
)

(define-map user-badges
    {
        user: principal,
        badge-id: uint,
    }
    {
        earned: bool,
        earned-at: uint,
    }
)

(define-private (is-contract-owner)
    (match (var-get contract-owner)
        owner (is-eq tx-sender owner)
        false
    )
)

(define-private (is-authorized)
    (or (is-contract-owner) (default-to false (map-get? verifiers tx-sender)))
)

(define-private (is-valid-waste-type (w (string-ascii 20)))
    (match (map-get? waste-types w)
        t (get active t)
        false
    )
)

(define-private (is-valid-location (loc (string-ascii 50)))
    (match (map-get? locations loc)
        l (get active l)
        false
    )
)

(define-private (get-waste-multiplier (w (string-ascii 20)))
    (match (map-get? waste-types w)
        t (get multiplier t)
        u1
    )
)

(define-private (calculate-reward
        (amount uint)
        (w (string-ascii 20))
    )
    (let (
            (base-reward (* amount (var-get reward-rate)))
            (multiplier (get-waste-multiplier w))
        )
        (* base-reward multiplier)
    )
)

(define-private (update-user-stats
        (user principal)
        (reward uint)
    )
    (let (
            (current-data (default-to {
                registered: false,
                total-reports: u0,
                total-rewards: u0,
                reputation-score: u0,
            }
                (map-get? users user)
            ))
            (new-total-reports (+ (get total-reports current-data) u1))
            (new-total-rewards (+ (get total-rewards current-data) reward))
            (new-reputation (+ (get reputation-score current-data) u1))
        )
        (map-set users user {
            registered: true,
            total-reports: new-total-reports,
            total-rewards: new-total-rewards,
            reputation-score: new-reputation,
        })
    )
)

(define-private (check-user-milestone
        (user principal)
        (milestone-type (string-ascii 20))
        (milestone-value uint)
    )
    (let ((u-info (default-to {
            registered: false,
            total-reports: u0,
            total-rewards: u0,
            reputation-score: u0,
        }
            (map-get? users user)
        )))
        (if (is-eq milestone-type "reports")
            (>= (get total-reports u-info) milestone-value)
            (if (is-eq milestone-type "rewards")
                (>= (get total-rewards u-info) milestone-value)
                (if (is-eq milestone-type "reputation")
                    (>= (get reputation-score u-info) milestone-value)
                    false
                )
            )
        )
    )
)

(define-public (init-owner)
    (if (is-none (var-get contract-owner))
        (begin
            (var-set contract-owner (some tx-sender))
            (ok true)
        )
        ERR_NOT_AUTHORIZED
    )
)

(define-public (register-user)
    (let ((existing (map-get? users tx-sender)))
        (if (is-some existing)
            ERR_ALREADY_REGISTERED
            (begin
                (map-set users tx-sender {
                    registered: true,
                    total-reports: u0,
                    total-rewards: u0,
                    reputation-score: u0,
                })
                (var-set total-users (+ (var-get total-users) u1))
                (ok true)
            )
        )
    )
)

(define-public (add-waste-type
        (w (string-ascii 20))
        (multiplier uint)
    )
    (if (is-contract-owner)
        (begin
            (map-set waste-types w {
                multiplier: multiplier,
                active: true,
            })
            (ok true)
        )
        ERR_NOT_AUTHORIZED
    )
)

(define-public (add-location (loc (string-ascii 50)))
    (if (is-contract-owner)
        (begin
            (map-set locations loc {
                active: true,
                total-reports: u0,
            })
            (ok true)
        )
        ERR_NOT_AUTHORIZED
    )
)

(define-public (set-verifier
        (who principal)
        (value bool)
    )
    (if (is-contract-owner)
        (begin
            (map-set verifiers who value)
            (ok true)
        )
        ERR_NOT_AUTHORIZED
    )
)

(define-public (report-waste-disposal
        (w (string-ascii 20))
        (amount uint)
        (loc (string-ascii 50))
    )
    (let (
            (u (map-get? users tx-sender))
            (rid (var-get next-report-id))
            (ts burn-block-height)
        )
        (if (is-none u)
            ERR_USER_NOT_FOUND
            (if (not (is-valid-waste-type w))
                ERR_INVALID_WASTE_TYPE
                (if (not (is-valid-location loc))
                    ERR_INVALID_LOCATION
                    (if (is-eq amount u0)
                        ERR_INVALID_AMOUNT
                        (begin
                            (map-set waste-reports rid {
                                reporter: tx-sender,
                                waste-type: w,
                                amount: amount,
                                location: loc,
                                timestamp: ts,
                                verified: false,
                                reward-claimed: false,
                            })
                            (var-set next-report-id (+ rid u1))
                            (var-set total-waste-collected
                                (+ (var-get total-waste-collected) amount)
                            )
                            (let ((loc-info (map-get? locations loc)))
                                (match loc-info
                                    l (map-set locations loc
                                        (merge l { total-reports: (+ (get total-reports l) u1) })
                                    )
                                    true
                                )
                            )
                            (ok rid)
                        )
                    )
                )
            )
        )
    )
)

(define-public (verify-report (rid uint))
    (if (is-authorized)
        (let ((r (map-get? waste-reports rid)))
            (match r
                data (if (get verified data)
                    ERR_ALREADY_VERIFIED
                    (let (
                            (reward (calculate-reward (get amount data)
                                (get waste-type data)
                            ))
                            (reporter (get reporter data))
                        )
                        (map-set waste-reports rid
                            (merge data { verified: true })
                        )
                        (try! (ft-mint? waste-token reward reporter))
                        (update-user-stats reporter reward)
                        (ok reward)
                    )
                )
                ERR_REPORT_NOT_FOUND
            )
        )
        ERR_NOT_AUTHORIZED
    )
)

(define-public (claim-reward (rid uint))
    (let ((r (map-get? waste-reports rid)))
        (match r
            data (if (not (is-eq (get reporter data) tx-sender))
                ERR_NOT_AUTHORIZED
                (if (not (get verified data))
                    ERR_NOT_VERIFIED
                    (if (get reward-claimed data)
                        ERR_ALREADY_CLAIMED
                        (let ((reward (calculate-reward (get amount data)
                                (get waste-type data)
                            )))
                            (map-set waste-reports rid
                                (merge data { reward-claimed: true })
                            )
                            (ok reward)
                        )
                    )
                )
            )
            ERR_REPORT_NOT_FOUND
        )
    )
)

(define-public (transfer-tokens
        (amount uint)
        (recipient principal)
    )
    (ft-transfer? waste-token amount tx-sender recipient)
)

(define-public (set-reward-rate (new-rate uint))
    (if (is-contract-owner)
        (begin
            (var-set reward-rate new-rate)
            (ok true)
        )
        ERR_NOT_AUTHORIZED
    )
)

(define-public (create-badge
        (name (string-ascii 30))
        (description (string-ascii 100))
        (milestone-type (string-ascii 20))
        (milestone-value uint)
        (bonus-reward uint)
    )
    (if (is-contract-owner)
        (let ((bid (var-get next-badge-id)))
            (map-set badges bid {
                name: name,
                description: description,
                milestone-type: milestone-type,
                milestone-value: milestone-value,
                bonus-reward: bonus-reward,
                active: true,
            })
            (var-set next-badge-id (+ bid u1))
            (ok bid)
        )
        ERR_NOT_AUTHORIZED
    )
)

(define-public (claim-badge (badge-id uint))
    (let (
            (badge-info (map-get? badges badge-id))
            (user-badge-key {
                user: tx-sender,
                badge-id: badge-id,
            })
            (already-earned (map-get? user-badges user-badge-key))
        )
        (match badge-info
            badge-data (if (not (get active badge-data))
                ERR_BADGE_NOT_FOUND
                (if (is-some already-earned)
                    ERR_BADGE_ALREADY_EARNED
                    (if (check-user-milestone tx-sender
                            (get milestone-type badge-data)
                            (get milestone-value badge-data)
                        )
                        (begin
                            (map-set user-badges user-badge-key {
                                earned: true,
                                earned-at: burn-block-height,
                            })
                            (var-set total-badges-earned
                                (+ (var-get total-badges-earned) u1)
                            )
                            (try! (ft-mint? waste-token (get bonus-reward badge-data)
                                tx-sender
                            ))
                            (ok (get bonus-reward badge-data))
                        )
                        ERR_MILESTONE_NOT_REACHED
                    )
                )
            )
            ERR_BADGE_NOT_FOUND
        )
    )
)

(define-public (deactivate-badge (badge-id uint))
    (if (is-contract-owner)
        (let ((badge-info (map-get? badges badge-id)))
            (match badge-info
                badge-data (begin
                    (map-set badges badge-id (merge badge-data { active: false }))
                    (ok true)
                )
                ERR_BADGE_NOT_FOUND
            )
        )
        ERR_NOT_AUTHORIZED
    )
)

(define-read-only (get-user-info (user principal))
    (map-get? users user)
)

(define-read-only (get-report-info (rid uint))
    (map-get? waste-reports rid)
)

(define-read-only (get-waste-type-info (w (string-ascii 20)))
    (map-get? waste-types w)
)

(define-read-only (get-location-info (loc (string-ascii 50)))
    (map-get? locations loc)
)

(define-read-only (get-contract-stats)
    {
        total-users: (var-get total-users),
        total-waste-collected: (var-get total-waste-collected),
        next-report-id: (var-get next-report-id),
        reward-rate: (var-get reward-rate),
    }
)

(define-read-only (get-token-balance (user principal))
    (ft-get-balance waste-token user)
)

(define-read-only (get-total-token-supply)
    (ft-get-supply waste-token)
)

(define-read-only (get-verifier-status (user principal))
    (default-to false (map-get? verifiers user))
)

(define-read-only (get-contract-owner)
    (var-get contract-owner)
)

(define-read-only (get-badge-info (badge-id uint))
    (map-get? badges badge-id)
)

(define-read-only (get-user-badge-status
        (user principal)
        (badge-id uint)
    )
    (map-get? user-badges {
        user: user,
        badge-id: badge-id,
    })
)

(define-read-only (get-badge-stats)
    {
        next-badge-id: (var-get next-badge-id),
        total-badges-earned: (var-get total-badges-earned),
    }
)

(define-read-only (can-claim-badge
        (user principal)
        (badge-id uint)
    )
    (let (
            (badge-info (map-get? badges badge-id))
            (user-badge-key {
                user: user,
                badge-id: badge-id,
            })
            (already-earned (map-get? user-badges user-badge-key))
        )
        (match badge-info
            badge-data (and
                (get active badge-data)
                (is-none already-earned)
                (check-user-milestone user (get milestone-type badge-data)
                    (get milestone-value badge-data)
                )
            )
            false
        )
    )
)

(begin
    (try! (init-owner))
    (try! (add-waste-type "plastic" u2))
    (try! (add-waste-type "paper" u1))
    (try! (add-waste-type "glass" u3))
    (try! (add-waste-type "metal" u4))
    (try! (add-waste-type "organic" u1))
    (try! (add-location "park"))
    (try! (add-location "street"))
    (try! (add-location "beach"))
    (try! (add-location "school"))
    (try! (add-location "office"))
    (try! (create-badge "Beginner" "Complete your first 5 reports" "reports" u5 u50))
    (try! (create-badge "Intermediate" "Complete 20 waste reports" "reports" u20 u200))
    (try! (create-badge "Expert" "Complete 50 waste reports" "reports" u50 u500))
    (try! (create-badge "Reward Hunter" "Earn 1000 tokens" "rewards" u1000 u100))
    (try! (create-badge "Eco Warrior" "Reach reputation score of 100" "reputation" u100
        u1000
    ))
)
