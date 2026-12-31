# CampusCash (CashMate) — Full Technical Project Report
**Peer-to-Peer Cash & Digital Money Matching Mobile Platform for College Campuses**

---

## Executive Summary

**CampusCash** (also branded as **CashMate**) is an enterprise-grade mobile application developed with **Flutter** and **Google Firebase** to solve the pervasive college campus liquidity mismatch problem. On university campuses, students frequently find themselves in situations where they have physical cash but need digital money (UPI / wallet transfers) to pay college fees, canteen dues, or split online bills; conversely, other students possess ample digital funds but need immediate physical cash for local printouts, auto-rickshaw fares, or vendors lacking UPI connectivity.

CampusCash provides an automated, secure, and pseudonymous discovery and state coordination platform that pairs students with opposite requirements for the exact same amount. Operating on a **Strict Zero-Financial-Liability Architecture**, CampusCash **never** holds, escrows, processes, or transmits actual money. Instead, it provides atomic matching, in-person meetup verification via a **4-Digit Handshake PIN**, real-time peer meetup coordination chat, and dual receipt confirmation with a verifiable trust and reliability rating system.

---

## 1. Project Overview & Visual Showcase

### Mobile Application Mockups & Core Interfaces

| Complete Application Mockup Showcase | Modern Dark-Mode Stitch UI Dashboard |
| :---: | :---: |
| ![CampusCash Mobile Application Complete Mockup Showcase](screenshots/mockups.png) | ![CashMate Modern Dark-Mode Stitch UI Home Dashboard](screenshots/stitch_dashboard.png) |

| Real-Time Match Radar & Feed | Secure Student Authentication Flow |
| :---: | :---: |
| ![Real-Time Radar & Compatible Peer Exchange Matches](screenshots/stitch_radar.png) | ![CampusCash Secure Student Authentication Flow](screenshots/login_hero.png) |

### Visual Interface Highlights
1. **Unified Dashboard**: Instant switch between "Need Cash" and "Have Cash", quick amount selectors (₹100, ₹200, ₹500, ₹2,000), live campus activity tickers, and current active request telemetry.
2. **Real-Time Match Radar**: Animated radar scanner that monitors the Firestore request pool and automatically pairs reciprocal demands.
3. **In-Person Meetup Handshake**: Dedicated connection view featuring campus spot directions, "I've Arrived" check-in, 4-digit Handshake PIN anti-fraud protection, and ephemeral in-app coordination chat.
4. **Trust & Safety Center**: Multi-dimensional student profiles featuring verified peer reviews, qualitative tags (*Punctual*, *Exact Cash*, *Smooth UPI*), no-show warnings, and block/report mechanisms.

---

## 2. Problem Statement & Existing vs. Proposed Analysis

### The Campus Liquidity Dilemma
College students encounter persistent cash-flow friction on a daily basis:
* **The Digital-Only Student**: Many students carry zero cash and rely entirely on UPI. When cafeteria internet servers go down, Xerox shops refuse digital payments, or bus conductors demand hard cash, they are left stranded.
* **The Cash-Rich Student**: Other students receive cash allowances from parents or withdraw from distant ATMs, accumulating physical notes that they cannot use to pay online semester fees, food delivery orders, or shared OTT subscriptions.
* **Informal Friction**: Currently, students spam WhatsApp/Telegram batch groups or hostel corridors with messages like *"Anyone have 500 cash? I will GPay!"*. This exposes personal phone numbers, causes spam, invites ghosting, and lacks accountability.

### Existing System vs. CampusCash

| Dimension | Informal Manual Method (WhatsApp / Groups) | CampusCash Platform |
| :--- | :--- | :--- |
| **Discovery** | Manual broadcasts across chaotic group chats | Automated algorithmic matching in < 1 second |
| **Privacy** | Personal mobile numbers exposed publicly | Pseudonymous matching with in-app meetup chat |
| **Fairness & Race Conditions** | Multiple people reply; awkward cancellations | Atomic Firestore transaction locking (First-Come, First-Served) |
| **Location Coordination** | Vague messages (*"Meet near building"*) | Pre-selected campus landmark tags & arrival check-in |
| **Physical Verification** | Risk of handing cash to the wrong person in crowds | **4-Digit Handshake PIN** displayed on cash holder's screen |
| **Accountability & Trust** | Zero recourse if someone flakes or scams | Verified peer ratings, no-show strike counters, weighted reliability % |
| **Financial Liability** | P2P risk with no historical audit | Strict zero-escrow model with immutable digital receipts |

---

## 3. System Architecture & High-Level Design

The system adheres to a reactive, clean architecture separating presentation, state management, domain business logic, and cloud data infrastructure.

```mermaid
flowchart TD
    subgraph Client["📱 Mobile Client (Flutter / Material 3)"]
        UI["Presentation Layer\n(Screens & Widgets)"]
        Riverpod["State Management Layer\n(Riverpod Notifiers & StreamProviders)"]
        Services["Domain Services\n(ExchangeService, AuthService, NotificationService)"]
        UI <--> Riverpod
        Riverpod <--> Services
    end

    subgraph Firebase["☁️ Google Firebase Cloud Infrastructure"]
        Auth["Firebase Authentication\n(Email/Password & Token Validation)"]
        Firestore["Cloud Firestore Database\n(Atomic Transactions & Realtime Streams)"]
        FCM["Firebase Cloud Messaging\n(Push Handshake & Match Alerts)"]
        Rules["Firestore Security Rules\n(Field Immutability & Access Control)"]
    end

    Services <--> Auth
    Services <--> Firestore
    Services <--> FCM
    Firestore --- Rules

    subgraph Operations["🤝 Real-World Physical Workflow"]
        Match["Algorithm Match Found"]
        PIN["In-Person 4-Digit Handshake PIN"]
        CashSwap["Physical Cash ↔ UPI Transfer"]
        DualConfirm["Dual In-App Receipt Confirmation"]
        Audit["Immutable History & Rating"]

        Match --> PIN --> CashSwap --> DualConfirm --> Audit
    end

    Firestore <--> Operations
```

---

## 4. Concurrency Control & Atomic Matching Engine

A critical challenge in peer-to-peer exchanges is preventing **race conditions** and **double matches** when hundreds of students post or accept requests simultaneously.

### Exact Matching Condition
A valid reciprocal match between Request $A$ and Request $B$ satisfies:
$$\text{Req}_A.\text{has} = \text{Req}_B.\text{wants} \quad \land \quad \text{Req}_A.\text{wants} = \text{Req}_B.\text{has} \quad \land \quad \text{Req}_A.\text{amount} = \text{Req}_B.\text{amount} \quad \land \quad \text{Req}_A.\text{userId} \neq \text{Req}_B.\text{userId}$$

### Atomic Firestore Transaction Sequence

```mermaid
sequenceDiagram
    autonumber
    actor Alice as Student A (Needs Digital, Has ₹500 Cash)
    participant FS as Cloud Firestore (Transactions)
    actor Bob as Student B (Needs Cash, Has ₹500 UPI)

    Alice->>FS: Create Request (amount: 500, has: cash, wants: digital)
    FS-->>Alice: Request created (status: 'searching')
    
    Bob->>FS: Create Request (amount: 500, has: digital, wants: cash)
    Note over Bob,FS: runTransaction() initiates
    FS->>FS: Query candidate requests where status == 'searching'
    FS->>FS: Read Doc A inside Transaction
    
    alt Doc A is still 'searching' & not locked
        FS->>FS: Generate 4-digit Meetup PIN (e.g., '4821')
        FS->>FS: Atomically mutate Doc A status -> 'matched'
        FS->>FS: Atomically mutate Doc B status -> 'matched'
        FS->>FS: Create /connections/{id} (status: 'pending')
        FS-->>Alice: Stream update: Match found!
        FS-->>Bob: Stream update: Match found!
    else Doc A was already claimed by another student
        FS-->>Bob: Transaction Aborts cleanly / retries with next match
    end
```

> **Double-Tap Lock Prevention**: In addition to Firestore atomic transactions, the platform creates a unique concurrency lock document in `userActiveLocks/{userId}`. This prevents a student from creating multiple simultaneous requests or spamming connection claims.

---

## 5. In-Person 4-Digit Handshake PIN & Meetup Security Flow

To eliminate the risk of accidental exchanges in crowded campus locations (such as college canteens or sports complexes), CampusCash incorporates an **In-Person Meetup Verification PIN** (inspired by ride-hailing / package verification systems):

```mermaid
flowchart TD
    Start["Students Arrive at Campus Landmark\n(e.g., Central Library Steps)"] --> Arrive["Both Mark 'I Have Arrived' in App"]
    Arrive --> DisplayPIN["Cash Holder's Screen Displays\nEphemeral 4-Digit PIN (e.g., 8392)"]
    DisplayPIN --> FaceToFace["Students Meet Face-to-Face\nCash Holder verbally shares 4-Digit PIN"]
    FaceToFace --> EnterPIN["Digital Payer Enters 4-Digit PIN\nin CampusCash App"]
    EnterPIN --> Validate{"PIN Matches in Firestore?"}
    Validate -- No --> Error["Show Error: Invalid PIN\nConfirmation Buttons Remain Locked"]
    Validate -- Yes --> Unlock["Unlock Confirmation Screen & Set pinVerified = true"]
    Unlock --> CashTransfer["1. Digital Payer Sends ₹500 via UPI\n2. Cash Holder Hands Over ₹500 Notes"]
    CashTransfer --> DualReceipt["Both Tap 'Confirm Receipt of Funds'"]
    DualReceipt --> Completed["Exchange Status -> Completed\nPrompt for Verified Peer Review"]
```

---

## 6. Real Trust Signals & Campus Safety Engine

CampusCash rejects the flawed model where every user begins with a static 5.0 score that never changes. Instead, it deploys a real-time, tamper-resistant reputation engine governed by Firestore security rules.

### 1. Cumulative Weighted Rating
Whenever an exchange completes, both users rate each other on a scale of 1 to 5 stars and select qualitative performance tags (*Punctual*, *Polite*, *Exact Cash*, *Instant UPI*). Ratings are calculated transactionally:
$$\text{New Average Rating} = \frac{\text{Total Rating Points} + \text{Rating}}{\text{Rating Count} + 1}$$

### 2. Weighted Community Reliability Formula
To penalize flakes and no-shows, CampusCash tracks `noShowCount` and `cancellationCount`:
$$\text{Reliability Rate} = \frac{\text{Completed}}{\text{Completed} + \text{Cancellations} + 2 \times \text{NoShows}} \times 100\%$$

> **No-Show Weighting**: No-shows are weighted twice as heavily as pre-handshake cancellations because flaking in-person wastes student time and degrades campus trust. If a user accumulates no-show strikes, a prominent `⚠️ N No-Show Strike(s)` badge appears on their public cards.

### 3. Report and Block System
* **Confidential Reports**: Misconduct, counterfeit currency attempts, or aggressive behavior can be reported directly to the confidential `/reports` collection, accessible only to campus administrators.
* **Instant Mutual Exclusion**: Blocking a peer appends their UID to `users/{id}/blockedUsers`. Blocked peers are instantly excluded from matchmaking algorithms, public feeds, and direct connection requests.

---

## 7. Cloud Firestore Database Schema & ER Design

The database design uses denormalization strategically to ensure high-performance real-time reads without demanding costly Firestore composite indexes.

```mermaid
erDiagram
    USERS ||--o{ EXCHANGE_REQUESTS : creates
    USERS ||--o{ CONNECTIONS : participates_in
    USERS ||--o{ REVIEWS : writes_and_receives
    USERS ||--o{ REPORTS : submits
    CONNECTIONS ||--o{ CHAT_MESSAGES : contains
    CONNECTIONS ||--|| EXCHANGES : generates

    USERS {
        string userId PK
        string name
        string email
        string phone
        string campus
        int completedExchanges
        float rating
        int ratingCount
        int totalRatingPoints
        int noShowCount
        int cancellationCount
        array blockedUsers
        timestamp createdAt
    }

    EXCHANGE_REQUESTS {
        string requestId PK
        string userId FK
        int amount
        string has "cash | digital"
        string wants "digital | cash"
        string location
        string status "searching | matched | accepted | completed | cancelled"
        string matchedUserId
        string matchedRequestId
        timestamp expiresAt
        timestamp createdAt
        timestamp updatedAt
    }

    CONNECTIONS {
        string connectionId PK
        string userAId FK
        string userBId FK
        string userAName
        string userBName
        int amount
        string status "pending | accepted | completed | cancelled"
        bool userAAccepted
        bool userBAccepted
        bool userAArrived
        bool userBArrived
        string meetupPin "4-digit OTP"
        bool isPinVerified
        bool userAConfirmed
        bool userBConfirmed
        string location
        timestamp createdAt
    }

    CHAT_MESSAGES {
        string messageId PK
        string connectionId FK
        string senderId FK
        string text
        timestamp timestamp
        bool isRead
    }

    EXCHANGES {
        string exchangeId PK
        string connectionId FK
        string userAId FK
        string userBId FK
        int amount
        string location
        string status "completed"
        timestamp completedAt
    }

    REVIEWS {
        string reviewId PK
        string connectionId FK
        string fromUserId FK
        string toUserId FK
        float rating
        array tags
        string comment
        timestamp createdAt
    }

    REPORTS {
        string reportId PK
        string reporterId FK
        string reportedUserId FK
        string reason
        string details
        string connectionId
        timestamp createdAt
    }
```

---

## 8. Firestore Security Rules & Access Control Matrix

The application's integrity is protected by `firestore.rules` (Rules Version 2). Even if a malicious user decompiles the client APK, they cannot forge ratings, spoof completed exchanges, or hijack other users' requests.

| Collection | Read Permissions | Create Permissions | Update Permissions | Delete Permissions |
| :--- | :--- | :--- | :--- | :--- |
| **`users/{userId}`** | Any authenticated student | Owner only (`completedExchanges == 0`, `rating == 5.0`) | Owner (profile info only); Cloud atomic increments for ratings/strikes | Forbidden (`false`) |
| **`userActiveLocks/{userId}`** | Owner only | Owner only | Owner only | Owner only |
| **`exchangeRequests/{reqId}`** | Any authenticated student | Owner only; amount between ₹10 and ₹10,000 | Owner (while searching); Atomic counterparty match claim | Owner only |
| **`connections/{connId}`** | Only participants (User A & B) | Only participants; amount ₹10 – ₹10,000 | Only participants; immutable IDs; sealed when completed/cancelled | Forbidden (`false`) |
| **`exchanges/{exId}`** | Only participants | Only participants; immutable `completed` status | Forbidden (`false`) | Forbidden (`false`) |
| **`exchangeChats/{id}/messages`** | Only participants of connection | Only participants; sender must be auth caller; max length 1,000 chars | Forbidden (`false`) | Forbidden (`false`) |
| **`reviews/{revId}`** | Any authenticated student | Only authenticated exchange partner (1.0 – 5.0 rating) | Forbidden (`false`) | Forbidden (`false`) |
| **`reports/{repId}`** | Forbidden (Admin only) | Reporting user only | Forbidden (`false`) | Forbidden (`false`) |

---

## 9. State Lifecycle & Handshake Progression

```mermaid
stateDiagram-v2
    [*] --> Searching: Student creates Request
    Searching --> Matched: Counterparty found via atomic transaction
    Searching --> Cancelled: Timeout (30 min) or user cancels
    
    Matched --> Accepted: Both tap "Accept Match" within timeout
    Matched --> Cancelled: Either user declines or timeout
    
    Accepted --> InPersonMeetup: Users head to campus landmark
    InPersonMeetup --> Arrived: Both tap "I've Arrived"
    Arrived --> PINVerified: Cash holder shares 4-digit PIN; Payer enters it
    PINVerified --> ConfirmPending: Offline cash & UPI exchanged; 1st user confirms
    ConfirmPending --> Completed: 2nd user confirms receipt
    
    Accepted --> Cancelled: User cancels post-handshake (cancellation penalty applied)
    PINVerified --> NoShowReported: Counterparty flags No-Show (strike applied)
    
    Completed --> Reviewed: Both submit verified peer ratings
    Reviewed --> [*]
```

---

## 10. Automated Testing & Verification Suite

CampusCash includes a suite of 10 automated test suites verifying critical functionality across unit, integration, and widget layers:

1. **`matching_logic_test.dart`**: Tests exact amount matching, reciprocal `has` and `wants` alignment, user ID differentiation, and stale request expiration filters.
2. **`exchange_lifecycle_test.dart`**: Tests state transitions (`searching` $\rightarrow$ `matched` $\rightarrow$ `accepted` $\rightarrow$ `completed`), dual confirmation resolution, and rollback mechanisms.
3. **`auth_validation_test.dart`**: Tests email formats, college domain validations, password complexity, and null safety.
4. **`connection_model_test.dart`**: Tests serialization/deserialization, deterministic connection ID generation (`reqA_reqB`), and arrival check-in flags.
5. **`chat_message_model_test.dart`**: Tests real-time message JSON encoding, read receipts, and timestamp parsing.
6. **`connections_screen_test.dart`**: Widget tests for filter tab switching (Active / Completed / All), pull-to-refresh animations, and empty states.
7. **`requests_screen_test.dart`**: Widget tests for marketplace card rendering, search filtering, and location badge displays.
8. **`history_and_profile_screen_test.dart`**: Tests historical transaction list rendering, trust rating formula accuracy, and strike displays.
9. **`notifications_test.dart`**: Tests push notification payload handling for match discovery and connection updates.
10. **`widget_test.dart`**: Base smoke test verifying MaterialApp initialization and theme injection.

---

## 11. Viva Voce Cheat Sheet & Defense Guide

### Q1: Why doesn't the app handle payment transactions through a payment gateway?
> **Answer**: Implementing a direct payment gateway requires a Reserve Bank / financial banking license, escrow bank account infrastructure, merchant KYC, and stringent PCI-DSS compliance. For an academic campus project, CampusCash acts strictly as a **discovery and state coordination engine**. Students use their existing UPI apps (Google Pay, PhonePe, Paytm) or physical paper currency directly, avoiding financial liability and legal overhead while delivering immediate value.

### Q2: How does the app prevent race conditions if two students tap "Accept" simultaneously?
> **Answer**: All match bindings and state transitions are executed inside **Cloud Firestore Transactions (`runTransaction`)**. Inside the transaction, the engine reads the document, verifies that `status == 'searching'`, and writes the new `matched` state atomically. If another student's transaction attempts to claim the same request concurrently, Firestore's optimistic concurrency control rejects the second transaction, preventing double-matching.

### Q3: How do you prevent a student from claiming they gave cash when they didn't?
> **Answer**: CampusCash implements a two-tier verification guard:
> 1. **In-Person 4-Digit Handshake PIN**: The confirmation buttons remain locked until the digital sender asks for the 4-digit PIN displayed on the cash holder's screen and enters it into their app. This proves both students are standing face-to-face.
> 2. **Dual Receipt Confirmation**: The transaction only marks `completed` when **both** `userAConfirmed` and `userBConfirmed` evaluate to true. If a dispute occurs, either user can refuse confirmation and flag a report.

### Q4: How does the system handle students who flake or fail to show up?
> **Answer**: CampusCash implements the **No-Show Tracking & Strike Counter**. If a student fails to arrive at the agreed location, their peer can submit an official "Report No-Show". This increments `noShowCount` on the offender's profile and surfaces a prominent public warning badge (`⚠️ N No-Show Strikes`). Furthermore, the **Weighted Reliability Metric** weights no-shows $2\times$ heavier than ordinary cancellations:
> $$\text{Reliability Rate} = \frac{\text{Completed}}{\text{Completed} + \text{Cancellations} + 2 \times \text{NoShows}} \times 100\%$$

### Q5: How is student privacy protected?
> **Answer**: Personal telephone numbers and bank account details are never exposed to counterparties. Students coordinate using an ephemeral, in-app meetup chat tied strictly to the active `connectionId`. Once the exchange completes, the chat is closed.

---

## 12. Project Directory Structure

```text
campus_cash/
├── lib/
│   ├── main.dart                                # Application entry point & service initialization
│   ├── app/
│   │   ├── app.dart                             # MaterialApp & Riverpod provider scope
│   │   └── theme.dart                           # Material 3 typography & color palette
│   ├── core/
│   │   ├── constants/
│   │   │   ├── app_colors.dart                  # Hex brand colors & semantic status tokens
│   │   │   └── app_strings.dart                 # Text strings & error sanitizers
│   │   ├── services/
│   │   │   └── push_notification_service.dart   # FCM registration & local notifications
│   │   └── widgets/                             # Reusable UI components (Buttons, Fields, Badges)
│   ├── features/
│   │   ├── auth/                                # Login, Register, Forgot Password, Onboarding
│   │   ├── home/                                # Home Dashboard, Navigation, Notifications
│   │   ├── exchange/                            # Requests feed, Match Radar, Connection Details, Meetup Chat
│   │   ├── history/                             # Completed exchanges audit trail
│   │   └── profile/                             # Trust score, reliability metric, settings, safety guides
│   └── models/                                  # UserModel, ExchangeRequestModel, ConnectionModel, etc.
├── test/                                        # 10 comprehensive unit & widget test suites
├── firestore.rules                              # Production security rules (Rules Version 2)
└── assets/
    └── images/                                  # Logos, mockups, and UI illustrations
```

---

## 13. Future Roadmap & Enhancements

1. **BLE (Bluetooth Low Energy) Beacon Proximity**: Automatically verify that two counterparties are within 3 meters before unlocking confirmation, augmenting the 4-digit PIN.
2. **College Identity Verification (Edu Email / OCR)**: Restrict registration to institutional email IDs (`@college.edu`) or student ID card scans.
3. **Multi-Denomination Partial Matching**: Enable fractional matching (e.g., matching a ₹1,000 cash request with two ₹500 digital requests).
4. **Campus Hotspot Heatmap**: Display live anonymized heatmaps of where exchange activity is highest on campus.

---
*Report generated for CampusCash (CashMate) Academic & Technical Evaluation.*

