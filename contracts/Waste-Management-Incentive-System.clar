(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_USER_NOT_FOUND (err u101))
(define-constant ERR_INVALID_WASTE_TYPE (err u102))
(define-constant ERR_INVALID_AMOUNT (err u103))
(define-constant ERR_INSUFFICIENT_BALANCE (err u104))
(define-constant ERR_ALREADY_REGISTERED (err u105))
(define-constant ERR_INVALID_LOCATION (err u106))
(define-constant ERR_REPORT_NOT_FOUND (err u107))
(define-constant ERR_ALREADY_VERIFIED (err u108))

(define-fungible-token waste-token)

(define-data-var total-users uint u0)
(define-data-var total-waste-collected uint u0)
(define-data-var next-report-id uint u1)
(define-data-var reward-rate uint u10)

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

(define-private (is-contract-owner)
    (is-eq tx-sender CONTRACT_OWNER)
)

(define-private (is-valid-waste-type (waste-type (string-ascii 20)))
    (match (map-get? waste-types waste-type)
        waste-info (get active waste-info)
        false
    )
)

(define-private (get-waste-multiplier (waste-type (string-ascii 20)))
    (match (map-get? waste-types waste-type)
        waste-info (get multiplier waste-info)
        u1
    )
)

(define-private (calculate-reward
        (amount uint)
        (waste-type (string-ascii 20))
    )
    (let (
            (base-reward (* amount (var-get reward-rate)))
            (multiplier (get-waste-multiplier waste-type))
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

(define-public (register-user)
    (let ((existing-user (map-get? users tx-sender)))
        (if (is-some existing-user)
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
        (waste-type (string-ascii 20))
        (multiplier uint)
    )
    (if (is-contract-owner)
        (begin
            (map-set waste-types waste-type {
                multiplier: multiplier,
                active: true,
            })
            (ok true)
        )
        ERR_NOT_AUTHORIZED
    )
)

(define-public (add-location (location (string-ascii 50)))
    (if (is-contract-owner)
        (begin
            (map-set locations location {
                active: true,
                total-reports: u0,
            })
            (ok true)
        )
        ERR_NOT_AUTHORIZED
    )
)

(define-public (report-waste-disposal
        (waste-type (string-ascii 20))
        (amount uint)
        (location (string-ascii 50))
    )
    (let (
            (user-data (map-get? users tx-sender))
            (report-id (var-get next-report-id))
            (current-block burn-block-height)
        )
        (if (is-none user-data)
            ERR_USER_NOT_FOUND
            (if (not (is-valid-waste-type waste-type))
                ERR_INVALID_WASTE_TYPE
                (if (is-eq amount u0)
                    ERR_INVALID_AMOUNT
                    (begin
                        (map-set waste-reports report-id {
                            reporter: tx-sender,
                            waste-type: waste-type,
                            amount: amount,
                            location: location,
                            timestamp: current-block,
                            verified: false,
                            reward-claimed: false,
                        })
                        (var-set next-report-id (+ report-id u1))
                        (var-set total-waste-collected
                            (+ (var-get total-waste-collected) amount)
                        )
                        (ok report-id)
                    )
                )
            )
        )
    )
)

(define-public (verify-report (report-id uint))
    (if (is-contract-owner)
        (let ((report (map-get? waste-reports report-id)))
            (match report
                report-data (if (get verified report-data)
                    ERR_ALREADY_VERIFIED
                    (let (
                            (reward (calculate-reward (get amount report-data)
                                (get waste-type report-data)
                            ))
                            (reporter (get reporter report-data))
                        )
                        (map-set waste-reports report-id
                            (merge report-data { verified: true })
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

(define-public (claim-reward (report-id uint))
    (let ((report (map-get? waste-reports report-id)))
        (match report
            report-data (if (not (is-eq (get reporter report-data) tx-sender))
                ERR_NOT_AUTHORIZED
                (if (not (get verified report-data))
                    (err u109)
                    (if (get reward-claimed report-data)
                        (err u110)
                        (let ((reward (calculate-reward (get amount report-data)
                                (get waste-type report-data)
                            )))
                            (map-set waste-reports report-id
                                (merge report-data { reward-claimed: true })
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

(define-read-only (get-user-info (user principal))
    (map-get? users user)
)

(define-read-only (get-report-info (report-id uint))
    (map-get? waste-reports report-id)
)

(define-read-only (get-waste-type-info (waste-type (string-ascii 20)))
    (map-get? waste-types waste-type)
)

(define-read-only (get-location-info (location (string-ascii 50)))
    (map-get? locations location)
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

(begin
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
)
