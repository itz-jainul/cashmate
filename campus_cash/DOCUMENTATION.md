# CampusCash --- Project Documentation & Viva Reference

## 1. Title
**CampusCash: Peer-to-Peer Cash and Digital Money Matching Application**

## 2. Abstract
CampusCash is a mobile application developed in Flutter with Firebase backend designed to solve the college campus liquidity mismatch problem. It facilitates reciprocal matching between students who have physical cash and desire digital money (UPI/wallets) and students who have digital money and require cash for the exact same amount. CampusCash acts strictly as a discovery and state coordination platform; it does not process, escrow, or transmit money, ensuring zero financial liability and strict privacy compliance.

## 3. Problem Statement
In collegiate environments, students frequently encounter cash-flow friction:
- Campus cafeterias, print shops, or local vendors may only accept cash or occasionally experience UPI server outages.
- Conversely, students without bank branch access nearby often accumulate cash and need digital money to pay fees, rent, or online subscriptions.
- Currently, finding a counterparty requires informal word-of-mouth or broadcast messages across group chats, which is inefficient, disruptive, and unreliable.

## 4. Objectives
1. Provide a reliable, automated matching platform for opposite cash/digital requirements.
2. Enforce atomic exact-amount matching with race condition prevention.
3. Facilitate a structured mutual handshake (acceptance and confirmation).
4. Provide auditability through historical exchange tracking.
5. Guarantee security by never collecting or storing banking credentials, UPI PINs, or passwords.

## 5. Existing System vs. Proposed System
| Dimension | Existing System (Informal/Manual) | Proposed System (CampusCash) |
| :--- | :--- | :--- |
| **Discovery** | Asking peers or spamming WhatsApp/Telegram groups | Automated real-time Firestore query matching |
| **Privacy** | Broadcasting personal phone numbers publicly | Pseudonymous matching with in-app state coordination |
| **Reliability** | High chance of ghosting or mismatched amounts | Atomic locking, mutual acceptance, and confirmation |
| **Audit Trail** | None | Full exchange history and trust rating |

## 6. Technologies Used
- **Frontend**: Flutter 3.44.4, Dart 3.12.2, Material 3 Design
- **State Management**: Riverpod (`flutter_riverpod`)
- **Backend / Cloud**: Firebase Authentication, Cloud Firestore, Firebase Cloud Messaging
- **Testing**: `flutter_test` (Unit tests for matching algorithm & widget tests for components)
- **Design & Layout**: Stitch UI

## 7. System Architecture
```text
                    ┌────────────────────────┐
                    │  CampusCash Mobile App │
                    │     (Flutter / M3)     │
                    └───────────┬────────────┘
                                │
               ┌────────────────┼────────────────┐
               ▼                ▼                ▼
         Firebase Auth      Firestore           FCM
               │                │                │
               │                ▼                │
               │        Matching Engine          │
               │   (Atomic DB Transactions)      │
               │                │                │
               └────────────────┼────────────────┘
                                ▼
                     Mutual Student Handshake
                                │
                                ▼
                      Offline Cash Exchange
                                │
                                ▼
                     Dual Receipt Confirmation
                                │
                                ▼
                     Persistent History Audit
```

## 8. Database Design
- **`users/{userId}`**: Stores profile metadata (`name`, `email`, `completedExchanges`, `rating`, `ratingCount`, `totalRatingPoints`, `noShowCount`, `cancellationCount`, `blockedUsers`, `createdAt`).
- **`exchangeRequests/{requestId}`**: Stores active exchange requests (`has`, `wants`, `amount`, `status`, `matchedUserId`, `matchedRequestId`, `userAccepted`, `expiresAt`, `location`, `userRating`, `userRatingCount`, `userNoShowCount`).
- **`connections/{connectionId}`**: Real-time handshake and confirmation coordination document (`userAId`, `userBId`, `status`, `userAAccepted`, `userBAccepted`, `userAConfirmed`, `userBConfirmed`, `userARated`, `userBRated`, `location`, `amount`).
- **`reviews/{reviewId}`**: Verified peer reviews post-exchange (`connectionId`, `fromUserId`, `fromUserName`, `toUserId`, `rating`, `tags`, `comment`, `createdAt`).
- **`reports/{reportId}`**: Confidential student conduct reports (`reporterId`, `reportedUserId`, `reason`, `details`, `connectionId`, `requestId`, `createdAt`).
- **`exchangeChats/{chatId}/messages/{messageId}`**: Real-time meetup coordination chat and 1-tap quick status pings without sharing personal phone numbers.
- **`notifications/{notificationId}`**: Realtime notifications for match found, handshake alerts, and completion reviews.

## 9. Matching Algorithm & Concurrency Model
A match occurs when:
$$\text{Req}_A.\text{has} == \text{Req}_B.\text{wants} \quad \land \quad \text{Req}_A.\text{wants} == \text{Req}_B.\text{has} \quad \land \quad \text{Req}_A.\text{amount} == \text{Req}_B.\text{amount} \quad \land \quad \text{Req}_A.\text{userId} \neq \text{Req}_B.\text{userId}$$

Concurrency safety is guaranteed through **Firestore Transactions** (`runTransaction`):
1. Both documents are read inside the transaction to verify `status == 'searching'`.
2. Both documents are atomically transitioned to `status == 'matched'`.
3. If another peer claims either request concurrently, the transaction fails and retries or cleanly aborts.
4. Blocked students are strictly filtered out of both algorithmic match searches and public request feeds.

## 10. Real Trust Signals & Campus Safety Engine
To prevent static "everyone starts at 5.0" gaming, CashMate employs real, multi-dimensional trust signals:
1. **Dynamic Cumulative Peer Ratings**:
   - Every completed exchange prompts both counterparties to rate each other (1 to 5 stars) and select qualitative tags (*Punctual*, *Exact Cash*, *Smooth UPI*, *Polite*).
   - Average ratings are updated transactionally:
     $$\text{New Rating} = \frac{\text{Total Rating Points} + \text{Rating}}{\text{Rating Count} + 1}$$
   - Profiles with 0 reviews display as `New Peer (5.0 base)` and dynamically transition upon their first review.
2. **No-Show Tracking & Strike Counter**:
   - If a peer flakes at the agreed meetup spot, the counterparty can submit an official "Report No-Show".
   - This increments `noShowCount` on the violator's profile and surfaces a prominent warning badge (`⚠️ N No-Show Strike(s)`) across public request cards and connection details.
3. **Post-Handshake Cancellation Penalty**:
   - Pre-handshake cancellation (`pending` status before mutual acceptance) incurs no penalty.
   - Cancelling post-handshake (`connected` status after both agreed to meet) increments `cancellationCount`, penalizing the flaking party's reliability score.
4. **Community Reliability Metric**:
   $$\text{Reliability Rate} = \frac{\text{Completed}}{\text{Completed} + \text{Cancellations} + 2 \times \text{NoShows}} \times 100\%$$
   No-shows are weighted 2x heavier than cancellations, incentivizing students to always honor meetups.
5. **Report & Block System**:
   - Students can report inappropriate behavior, counterfeit currency, or banking scam attempts to the confidential `reports` collection.
   - Blocking peers adds them to the user's `blockedUsers` array, instantly excluding them from matchmaking transactions, public request feeds, and direct connections.
6. **In-Person Meetup Handshake PIN & Arrival Verification**:
   - **Arrival Check-In**: Students can mark "I've Arrived" to notify their counterparty that they have reached the designated spot.
   - **4-Digit Handshake PIN**: The cash holder's app displays an ephemeral 4-digit code. The digital payer must physically ask for this code and enter it on their screen to unlock the exchange confirmation.
   - **Anti-Fraud Guard**: This guarantees both parties are standing face-to-face, prevents accidental transfers to the wrong student in a crowded cafeteria, and creates an audit trail.

## 11. Security & Privacy
1. **Firestore Security Rules**: Field-level validation ensures clients cannot self-grant completed exchanges, spoof trust scores, or tamper with peer rating counts.
2. **Zero-Credential Architecture**: The app strictly prohibits asking for or storing UPI PINs, bank details, card CVVs, or OTPs.
3. **Transient Intent**: Requests expire automatically after 30 minutes to prevent stale matches.

## 12. Viva Voce Cheat Sheet
- **Q1: Why doesn't the app handle payment transactions directly?**
  *Ans*: Implementing a payment gateway requires financial licensing, escrow banking, and PCI-DSS compliance. For an academic mini-project, matching intent while students settle peer-to-peer via their existing UPI apps provides immediate utility without financial risk.
- **Q2: How do you prevent double-matching under high traffic?**
  *Ans*: Through Firestore atomic transactions. Before mutating status to `matched`, the transaction verifies that both documents are still in the `searching` state.
- **Q3: What happens if a student claims money was not received?**
  *Ans*: The system requires dual confirmation (`userAConfirmed` AND `userBConfirmed`). An exchange only transitions to `completed` when both parties confirm. Either user can cancel if agreement is not reached.
- **Q4: Everyone starts with a 5.0 rating. How does CashMate prevent ratings from remaining static?**
  *Ans*: CashMate implements post-exchange verified reviews. Once both parties confirm receipt, an interactive rating modal captures 1-5 star ratings and feedback tags. True cumulative average ratings are updated in Firestore transactions, and public cards showcase real review counts (`★ 4.8 (12 reviews)`).
- **Q5: How does the system handle students who fail to show up or cancel frequently?**
  *Ans*: CashMate tracks `noShowCount` and `cancellationCount`. Reporting a no-show gives the violator a public warning strike and severely impacts their reliability rate (`completed / (completed + cancellations + 2*noShows)`). Post-handshake cancellations also apply a reliability penalty.
- **Q6: How does the block and report mechanism protect student privacy and safety?**
  *Ans*: Confidential reports are routed to an admin `reports` collection. Blocked user IDs are stored in the user profile and filtered at both the UI stream level and Firestore matching transaction level to prevent any future interaction.
- **Q7: How does the app verify that the two students actually met at the common place?**
  *Ans*: CashMate implements an in-person 4-digit Meetup Handshake PIN (similar to Uber/Amazon delivery OTP). The cash holder displays a secure 4-digit PIN. The digital sender must physically meet them, ask for the PIN, and enter it in their app. Until the PIN is verified in real-time Firestore, the receipt confirmation buttons remain locked, preventing remote fraud or accidental swaps with the wrong person.
