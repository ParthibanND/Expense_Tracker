# Flutter Expense Tracker - Project Analysis (Experienced User Perspective)

## Current Features Implemented (v1.5)

1.  **Persistent Local Storage**: Utilizes **Hive** for blazing-fast, offline-first data management.
2.  **Real-Time Reactivity**: Entire UI updates instantly via `StreamBuilder` and `watch()` methods.
3.  **Intelligent Dashboard**:
    *   Dynamic spend vs. budget calculation for the current month.
    *   Insight messages based on financial health.
    *   Quick-access to recent transactions.
4.  **Flexible Expense Management**:
    *   Dynamic category selection (synced with budgets).
    *   Search and advanced date filtering (All, Week, Month, Year).
5.  **Dynamic Budgeting**:
    *   Create custom categories with smart suggestions.
    *   Automatic "Uncategorized" migration when deleting categories to prevent data loss.
    *   "Untracked" card for visibility into spending outside of set budgets.
6.  **Advanced Utilities**:
    *   **Analytics Engine**: Pie charts, Bar charts (daily), and Line charts (monthly trends).
    *   **Recurring Engine**: Automated subscription/bill logging.
    *   **Automated Expense Detection**: Real-time SMS and notification parsing to detect and categorize transactions automatically (Android).
    *   **Multi-Currency**: Global currency symbol customization.
    *   **Data Portability**: CSV export functionality for external accounting.

---

## Potential Bugs & UX Friction (Identified by Power User)

1.  ~~**Bottom Nav Clutter (UX Bug)**~~ [FIXED]: 
    *   *Issue*: 7 tabs in the bottom navigation bar was overwhelming.
    *   *Resolution*: "Profile", "Recurring", and "Analytics" have been moved into a "More" menu to regain focus on core tasks (Home, Expenses, Add, Budget).
2.  **The "Income" Gap**: 
    *   *Issue*: The app only tracks outflow. Users cannot see their actual "Net Balance" or "Savings Rate" because income isn't logged.
    *   *Fix*: Implement an "Income" transaction type and a "Balance" overview on the dashboard.
3.  **Account Isolation**: 
    *   *Issue*: Users can't distinguish between "Cash in hand" and "Bank Balance". 
    *   *Fix*: Introduce "Accounts" (Cash, Savings, Credit Card) and allow transactions to be linked to them.
4.  **Missing "Bulk Actions"**: 
    *   *Issue*: Deleting 10 wrong expenses requires 10 manual confirmation dialogs.
    *   *Fix*: Implement a long-press multi-select mode in the Expenses page for bulk deletion or category reassignment.
5.  **Duplicate Detection**: 
    *   *Issue*: Accidentally tapping "Add" twice creates duplicate entries.
    *   *Fix*: Implement a logic to warn users if a transaction with the same amount and category was created in the last 60 seconds.
6.  **Budget Rollover Logic**: 
    *   *Issue*: Budgets reset hard every month. If I save money in "Food" this month, that "win" isn't reflected in next month's available funds.
    *   *Fix*: Add a toggle for "Rollover Surplus" per budget category.

---

## Future Advanced Roadmap (Professional Grade)

### 1. **Financial Architecture**
*   **Income vs. Expense Tracking**: Full double-entry style tracking for a complete financial picture.
*   **Transfer Support**: Ability to move money between accounts (e.g., ATM withdrawal) without it being an "Expense".
*   **Transaction Splitting**: Split one $100 supermarket bill into $80 Food and $20 Household categories.

### 2. **Automation & Intelligence**
*   **Smart Categorization (ML)**: Upgrade the current basic text-matching SMS parser with local ML to suggest categories based on previous descriptions and broader transaction history.
*   **OCR Receipt Scanning**: Allow users to take a photo of a receipt and automatically extract the amount/date/store.
*   **Budget Alerts**: Push notifications when reaching 80% or 100% of a category limit.

### 3. **Privacy & Security**
*   **Biometric Lock**: FaceID/TouchID/Fingerprint protection for sensitive financial data.
*   **Cloud Sync/Backup**: Encrypted sync to Google Drive or iCloud (User-owned storage for privacy).

### 5. **Reporting & UI**
*   **Comparison Views**: Side-by-side analytics (This Month vs. Last Month).
*   **Data Export+**: PDF report generation with charts for tax/reimbursement purposes.
*   **Dark Mode Optimization**: Refine high-contrast themes for night-time logging.
