
## ✅ Suggested Names for Your Project (instead of *BookVault*)

Here are some name ideas that are:

* Suitable for a **blockchain-based digital library**
* Evoke ideas of knowledge, reading, or access
* Not in common use or taken on major platforms

| Name           | Meaning / Vibe                                 |
| -------------- | ---------------------------------------------- |
| **ReadLock**   | Access-controlled reading, secure & digital    |
| **LitChain**   | “Literature” + “Blockchain”                    |
| **Bibliotek**  | Nordic word for library, sounds modern & sleek |
| **InkBlock**   | Books (ink) and blockchain                     |
| **PagePass**   | Pass-based reading access                      |
| **Librys**     | A stylized take on "Libraries"                 |
| **Vaultome**   | Knowledge vault + suffix for "domain/home"     |
| **ChromaRead** | Vibrant reading experiences                    |
| **ScrollPort** | Evokes ancient scrolls and modern access       |
| **StackShelf** | Reference to bookshelves + Stacks blockchain   |

---

### ⭐ Top Pick: **InkBlock**

* Sounds modern and memorable
* Reflects both books (ink) and blockchain (block)
* Domain and repo likely to be available
* Perfect fit for a digital subscription library on-chain

Let me now generate a comprehensive `README.md` with this new name:

---

# 📚 InkBlock Protocol

**InkBlock** is a blockchain-powered digital library system built on the Stacks blockchain. It enables users to subscribe to reading plans using STX, tracks access using block height, and ensures secure, transparent subscriptions to curated digital content.

## 🚀 Overview

InkBlock offers decentralized access control for digital books, periodicals, and scholarly content. With multiple subscription plans, readers can choose their access level and duration, while administrators (librarians) manage plans, pricing, and content rights through on-chain logic.

---

## 📘 Table of Contents

* [Features](#features)
* [Architecture](#architecture)
* [Smart Contract Design](#smart-contract-design)
* [Subscription Lifecycle](#subscription-lifecycle)
* [Public Interfaces](#public-interfaces)
* [Admin Interfaces](#admin-interfaces)
* [Error Codes](#error-codes)
* [Security Considerations](#security-considerations)
* [Development & Testing](#development--testing)
* [License](#license)

---

## ✨ Features

* 🔐 Secure, on-chain digital subscriptions
* ⏳ Block-height-based access tracking
* 🧾 Dynamic subscription plans
* 🔁 Auto-extension support for readers
* 💸 STX-based payments to the head librarian
* 📈 Reader and library analytics via smart contract state
* 👩‍🏫 Full admin control for plan management and librarian handover

---

## 🧱 Architecture

```
┌──────────────────────┐       ┌──────────────────────┐
│   Reader Records     │◄────►│   Library Registry    │
└──────────────────────┘       └──────────────────────┘
         ▲                                 ▲
         │                                 │
         ▼                                 ▼
  ┌────────────┐                  ┌──────────────────┐
  │ tx-sender  │                  │  Reading Plans    │
  └────────────┘                  └──────────────────┘
               ▲
               │
        ┌───────────────┐
        │ Head Librarian│
        └───────────────┘
```

---

## 🧾 Subscription Lifecycle

1. Reader calls `join-library` with a chosen plan and reading duration.
2. Contract:

   * Validates the plan.
   * Calculates fee.
   * Transfers STX to head librarian.
   * Creates `reader-record` and `library-registry` entries.
3. Reader can:

   * Extend access (`extend-reading-time`)
   * Leave anytime (`leave-library`)
   * Toggle auto-extension (`toggle-auto-extension`)

---

## 🔍 Smart Contract Design

* Language: **Clarity** (Stacks blockchain)
* Contract: `inkblock.clar`
* Subscription tracking via `block-height`
* Payment with **STX**, directly from reader to head librarian

---

## 🧑‍💻 Public Interfaces

### ✅ `join-library(plan-id, reading-blocks, auto-extend)`

* Starts a subscription.
* Transfers payment.
* Creates reader records.
* Returns: `ok (reader-id)` or `err`.

---

### ➕ `extend-reading-time(additional-blocks)`

* Extends current subscription duration.
* Calculates new fee and updates records.
* Returns: `ok (new-end-block)` or `err`.

---

### ❌ `leave-library()`

* Cancels subscription immediately.
* Revokes access and disables auto-extend.
* Returns: `ok true` or `err`.

---

### 🔁 `toggle-auto-extension()`

* Enables or disables auto-renewal.
* Returns: `ok (bool)` or `err`.

---

### 🔎 Read-Only Views

| Function                          | Description                            |
| --------------------------------- | -------------------------------------- |
| `get-reading-plan(plan-id)`       | View plan details                      |
| `get-reader-record(reader)`       | Fetch a reader's profile               |
| `get-library-entry(reader-id)`    | Check detailed subscription info       |
| `has-library-access(reader)`      | Whether access is currently valid      |
| `get-reading-blocks-left(reader)` | How many blocks remain in subscription |
| `calculate-subscription-fee(...)` | Pre-calculate cost of a subscription   |
| `get-head-librarian()`            | Current contract admin                 |

---

## 🛠️ Admin Interfaces

Accessible only by the **head librarian** (`tx-sender` == `head-librarian`):

### 📘 `create-reading-plan(...)`

* Adds a new subscription plan
* Returns: `ok (plan-id)`

---

### ✏️ `update-reading-plan(...)`

* Edits plan details
* Returns: `ok true`

---

### 🔑 `transfer-library-authority(new-librarian)`

* Transfers admin control
* Returns: `ok true`

---

## ⚠️ Error Codes

| Error Code | Meaning                    |
| ---------- | -------------------------- |
| `u200`     | Access Denied              |
| `u201`     | Invalid Reading Duration   |
| `u202`     | Insufficient Funds         |
| `u203`     | Active Subscription Exists |
| `u204`     | No Subscription Found      |
| `u205`     | Subscription Expired       |
| `u206`     | Invalid Plan               |

---

## 🛡 Security Considerations

* ✔ Only admin can manage plans and authority
* ✔ `try!` used for all `stx-transfer?` operations
* ✔ Block-height access ensures fairness
* ✔ Safe merge and unwrap patterns for map updates
* ⚠ Contract has not yet been audited

---
