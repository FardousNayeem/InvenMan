# InvenMan

**InvenMan** is a modern inventory management app built with Flutter for small businesses, resellers, and independent sellers who need a simple but practical way to manage stock, sales, warranties, and installment-based transactions.

The app is designed around real daily business workflows. Users can add products, update stock, record sales, track profit, manage customer details, monitor installment payments, and review a full activity history from one place.

## Screenshots

<img src="docs/screenshots/inventory-desktop.webp" alt="Inventory on desktop with stock summary" width="100%">

*Inventory on desktop with stock summary*

<table>
  <tr>
    <td width="50%"><img src="docs/screenshots/inventory.webp" alt="Inventory" width="100%"><br>Inventory</td>
    <td width="50%"><img src="docs/screenshots/shop-profile.webp" alt="Shop profile" width="100%"><br>Shop profile</td>
  </tr>
</table>

---

## Overview

InvenMan helps users manage the full lifecycle of items in inventory:

* add and organize products
* store pricing and supplier information
* attach images and warranty details
* sell products through direct or installment payments
* calculate and track profit
* maintain a searchable history of important actions

---

## Core Features

### Inventory Management

* Add, edit, and delete items
* Restock with a history entry, optionally updating the cost price
* Low stock and out of stock filters, with a low stock level you set in Settings
* Track stock levels and pricing
* Attach images and warranty details
* Search and sort inventory quickly

### Sales Management

* Record direct and installment-based sales
* Void a sale entered by mistake, with the option to return its units to stock
* Filter sales by period with revenue and profit totals
* Store customer details (name, phone, email, address)
* Call, SMS or WhatsApp a customer from their sale or plan (WhatsApp
  reminders for installments come with the due amount and date filled in)
* Automatically calculate profit
* Preserve warranty information at time of sale

### Installment Tracking

* Create installment plans from sales
* Track payments, balance, and progress
* Support partial and flexible payments, including zero down payment
* Filter plans by overdue, due this month, active or completed
* Monitor active, overdue, and completed plans

### History & Audit Trail

* Full timeline of app activity
* Track all key operations (sales, edits, payments, etc.)
* Searchable and chronologically grouped

### Privacy Controls

* Hide sensitive values like cost and profit
* Useful for shared usage scenarios

### Responsive UI

* Optimized for Android and Windows
* Clean, structured detail screens across modules

---

## Data Management (New)

InvenMan now includes a **portable backup system**:

### Backup & Restore

* Export data as a single `.inv` backup file
* Includes:

  * full SQLite database
  * product images
  * installment documents
* Import a backup two ways:

  * add its records to what is on this device
  * replace everything on this device (a safety copy is saved first)
* Automatic daily backup on app open; the newest 7 are kept
* On Android, the system cloud backup also keeps the database and settings
  (photos are left out to stay under Android's 25 MB limit)

### Invoices

* Every sale gets an invoice with a sequential, gap-free number (the number is
  issued in the same transaction as the sale)
* Shop profile sets the letterhead: name, logo, contact details, tax ID,
  accent colour, layout, A4 or 80mm receipt, terms and footer
* Open any sale and tap Invoice to preview, download, print, share or email it
* Email opens an editable message in your own mail app with the PDF attached;
  you tap Send. Optional automatic sending through your SMTP account (the
  password is kept in the system keychain, never in the database or backups)
* Voiding a sale keeps its invoice, marked void, so every number stays
  accounted for

### Analytics

* Week, month and year views: sales, profit, units, average sale, cash
  received, change against the previous period
* Per product drill-down from the best sellers list
* On-device models: Holt trend forecast with a likely range, robust detection
  of unusually busy days, stock days-left and reorder suggestions from sales
  velocity, ABC product classes, slow movers

### Spreadsheet Export

* Export inventory, sales or installments as CSV (opens in Excel and Google Sheets)

### Data Deletion

* Secure “Delete All Data” option
* Requires confirmation input to prevent accidental loss
* Completely wipes local database and stored files

### Notes

* All data is stored locally in the free version
* Importing in add mode asks first if the same backup was already imported
* Backups are fully portable across supported platforms

---

## Current Version

The free version focuses on **local-first inventory operations** with reliable data handling.

### Free Version Highlights

* local SQLite database
* inventory CRUD
* direct & installment sales
* profit tracking
* warranty tracking
* history tracking
* backup & restore system
* full data wipe controls
* responsive UI

---

## Planned Premium Version

The premium version will evolve InvenMan into a connected platform:

### Planned Features

* user authentication
* multi-device sync
* cloud backup & restore
* advanced analytics
* reporting tools
* AI-assisted features
* chatbot integration

The premium version will be built with a stronger architecture focused on sync, accounts, and scalability.

---

## Why InvenMan

InvenMan is designed for users who need practical business tracking without unnecessary complexity.

Ideal for:

* small retailers
* resellers
* installment-based sellers
* repair & resell businesses
* side-hustle businesses

---

## Development

```bash
flutter pub get
flutter analyze
flutter test
```

Tests run against an in-memory SQLite database and cover selling, stock,
installment schedules and payments, voiding sales, invoice numbering and
delivery, the PDF renderer, analytics,
backup replace and retention, phone number handling and CSV encoding.

A large-shop benchmark (2,000 items, 20,000 sales, 1,000 plans) is skipped by
default:

```bash
flutter test --run-skipped --tags perf test/perf
```

---

## Tech Stack

* Flutter
* Dart
* SQLite (sqflite)
* sqflite_common_ffi (desktop support)
* pdf and printing (invoices), flutter_email_sender (mail app hand-off),
  mailer (optional SMTP), flutter_secure_storage (SMTP password)

---

## Status

* Free version: **stable**
* Premium version: **planned**

---

## Vision

A complete inventory and sales platform for small businesses: strong local tools first, then sync, analytics and assistance.

---

## License

Apache License 2.0
See `LICENSE` for details.

---

## Author

**Fardous Nayeem**

* GitHub: https://github.com/FardousNayeem/
* LinkedIn: https://www.linkedin.com/in/fardous-nayeem/
