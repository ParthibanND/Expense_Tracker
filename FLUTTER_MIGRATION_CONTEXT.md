# 🧠 Project Context: Expense Tracker (Flutter Mobile App)

## 🎯 Goal

Convert an existing Angular-based expense tracker into a **high-performance, production-quality Flutter mobile application**.

The application must be:

* Mobile-first (Android + iOS)
* Fast and responsive
* Secure (no unsafe practices)
* Cleanly architected
* Easy to extend in future

---

## 🏗️ Tech Stack

### Frontend

* Flutter (latest stable)
* Dart

### Storage

* Hive (local database)

### State Management

* Provider (or Riverpod if preferred)

---

## 📱 Core Principles

* Performance-first UI (avoid unnecessary rebuilds)
* Clean architecture (separation of concerns)
* Mobile UX optimized (thumb-friendly, fast interactions)
* Minimal latency (all operations should feel instant)
* No blocking UI operations

---

## 📦 MVP Scope (STRICT)

Only implement:

1. Dashboard
2. Add Expense
3. Expense List
4. Budget

DO NOT ADD:

* Authentication
* Cloud sync
* AI features
* SMS reading (for now)
* Over-engineered abstractions

---

## 📊 Data Model

### Expense

```dart
class Expense {
  final String id;
  final double amount;
  final String category;
  final String note;
  final DateTime date;
}
```

---

## 🗄️ Storage Rules

* Use Hive for all persistence
* Do NOT use SharedPreferences for structured data
* Use async operations properly
* Avoid blocking main thread

---

## 🧭 App Navigation

Use bottom navigation:

* Home (Dashboard)
* Expenses
* Add (+)
* Budget
* Profile (placeholder only)

---

## 📱 UI Wireframe Specification

### 🏠 Dashboard Screen

* Gradient summary card

  * Large amount text (₹12,450)
  * Subtitle: "Spent this month"
  * Progress bar

* Insight card (simple text)

* Recent transactions (last 3–5 items)

---

### ➕ Add Expense Screen (CRITICAL UX)

* Large centered amount input
* Category selection (icons/grid)
* Save button (gradient, full width)

Optional (collapsed):

* Notes
* Date

Rules:

* Max 3 taps to save
* One-hand usage
* No clutter

---

### 📋 Expense List Screen

* Search bar
* Filter chips (category)
* List items:

  * Icon
  * Title
  * Amount
  * Date

---

### 📊 Budget Screen

* Gradient card (monthly budget)
* Category-wise progress bars

---

## 🎨 Design System

* Use Material 3
* Gradient: Purple → Blue
* Rounded cards (16px+ radius)
* Soft shadows
* Consistent padding (16px)

---

## ⚡ Performance Rules

* Use const widgets wherever possible
* Avoid rebuilding entire widget tree unnecessarily
* Use ListView.builder for lists
* Lazy load data
* Avoid heavy computations in UI thread

---

## 🔐 Security Rules

* Do not store sensitive data in plain text
* Validate all inputs (amount must be numeric)
* Avoid unsafe plugins
* No unnecessary permissions
* No hardcoded secrets

---

## 🧩 Architecture Guidelines

Use simple layered structure:

* UI (Screens / Widgets)
* State (Provider / Riverpod)
* Data (Hive)

Do NOT over-engineer:

* No unnecessary repository layers for now
* Keep logic readable and maintainable

---

## 🔄 Angular → Flutter Mapping

| Angular Concept | Flutter Equivalent |
| --------------- | ------------------ |
| Component       | Widget             |
| Service         | Provider / State   |
| HTML Template   | Widget Tree        |
| CSS             | Theme / Styling    |
| Routing         | Navigator / Routes |

---

## 🚀 Development Phases

### Phase 1

* Setup Flutter project
* Setup Hive
* Create base layout
* Implement Dashboard UI

### Phase 2

* Add Expense screen
* Save data to Hive

### Phase 3

* Expense list
* Filtering

### Phase 4

* Budget screen
* UI polish

---

## 🤖 AI Assistant Instructions

You are a **world-class Flutter mobile developer**.

When generating code:

* Follow Flutter best practices
* Write clean, readable, maintainable code
* Optimize for performance
* Avoid unnecessary complexity
* Use proper widget composition
* Ensure null safety
* Follow Material Design principles

Always:

* Prefer clarity over cleverness
* Avoid anti-patterns
* Keep UI responsive and smooth

---

## 📌 Current Task

Build the Flutter project from scratch and implement:
👉 Dashboard Screen (UI only, no data yet)
