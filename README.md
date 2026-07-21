# RepairPro - Professional Shop Inventory & Profit Tracking App

**RepairPro** is a production-ready mobile application designed for repair shop owners to manage shop inventory, track item sales, calculate per-unit and daily profit margins, and record repair service jobs.

---

## 📱 Features

- 📦 **Inventory Management:**
  - Add items with name, buying price, selling price, stock quantity, notes, and product image (Camera or Gallery).
  - Calculates profit margin per unit ($ amount and % percentage) automatically.
  - Category filters and dynamic live search.
  - Low-stock visual warning indicators (highlighted when quantity ≤ 2).
- 🛒 **Stock In & Stock Out:**
  - **Restock:** Add quantity when new items are purchased.
  - **Sell:** Quick 1-tap sale recording with stock validation (prevents negative stock) and profit calculation.
- 📊 **Real-time "Today" Dashboard:**
  - View total profit and revenue earned today in real-time.
  - Breakdown of products sold and repair jobs completed today.
- 📅 **Date-Wise Sales & Work History:**
  - Complete historical log of past transactions stored permanently in Cloud Firestore.
  - Calendar picker and day selection to view revenue, profit, and items sold on any specific date.
- 🛠️ **Repair / Service Work Log:**
  - Log repair work description, charged amount, and parts cost.
  - Includes repair job net profit in daily totals.
- ☁️ **Firebase Sync & Offline Mode:**
  - Built on **Cloud Firestore** and **Firebase Storage**.
  - Local offline cache enabled for continuous usage without internet connectivity.

---

## 🚀 Downloading the APK from GitHub Actions

1. Go to the **Actions** tab on this GitHub repository.
2. Click on the latest workflow run named **Build Release APK**.
3. Under the **Artifacts** section at the bottom of the page, download **RepairPro-release-apk.zip**.
4. Extract the ZIP file to get `app-release.apk` and install it on your Android phone!

---

## 🔥 Firebase Setup Instructions

To connect RepairPro to your own Firebase project:

1. **Create Firebase Project:**
   - Go to [Firebase Console](https://console.firebase.google.com/).
   - Click **Add Project** and name it `RepairPro`.

2. **Add Android Application:**
   - Click the Android icon to register an app.
   - Enter Package Name: `com.repairpro.app`
   - Download the `google-services.json` configuration file.
   - Replace the file at `android/app/google-services.json` in this project repository.

3. **Enable Cloud Firestore:**
   - In Firebase Console, go to **Build -> Firestore Database**.
   - Click **Create Database** (Start in Production or Test Mode).
   - Collections (`items`, `sales`, `work_logs`) are created automatically as you use the app.

4. **Enable Firebase Storage:**
   - In Firebase Console, go to **Build -> Storage**.
   - Click **Get Started** and enable storage for storing product image uploads.

---

## 💻 Running Locally

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (latest stable)
- Android Studio / Android SDK (for Android Emulator or physical device)

### Steps
```bash
# 1. Clone repository
git clone https://github.com/AfaqPythonDev/RepairPro.git
cd RepairPro

# 2. Install dependencies
flutter pub get

# 3. Run on connected device or emulator
flutter run
```

---

## 🔨 Build Release APK locally

```bash
flutter build apk --release
```
The APK will be generated at `build/app/outputs/flutter-apk/app-release.apk`.
