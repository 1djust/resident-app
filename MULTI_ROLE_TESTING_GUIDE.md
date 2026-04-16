# Multi-Role Testing Guide (Admin, Resident, Security)

This guide explains how to run multiple instances of the Just In Resident App simultaneously on a low-spec Windows PC. This setup allows you to test interactions between different user roles (Admin, Resident, Security) in real-time without consuming massive amounts of RAM and hard drive space.

## The Strategy: Mixing Platforms

Instead of running 3 heavy Android Emulators, we mix platforms (Android, Web/Chrome, Web/Edge, or Windows Desktop) to keep resource usage to a minimum. 

### Benefits
- **Almost Zero Extra Disk Space:** Web and Windows targets use built-in browsers/OS features.
- **Low RAM Usage:** Chrome/Edge instances use a fraction of the RAM of an Android Emulator (~100MB vs >2GB).
- **Isolated Sessions:** Different platforms (Emulator vs. Chrome vs. Edge) maintain entirely separate local storage, meaning you can stay logged into 3 different accounts simultaneously without them automatically logging each other out.

---

## Step-by-Step Setup

### Prerequisites
1. Ensure your terminal is always inside the project root folder before running any Flutter commands:
   ```bash
   cd resident-app
   ```
2. You must always pass your Supabase configuration flags (`--dart-define`) when running the app. 

### Instance 1: The Resident (Android Emulator)
*Use this for testing mobile-specific UI, gestures, or native device features (camera, GPS).*
1. Open Android Studio -> Device Manager.
2. Launch your Android Emulator.
3. Open a terminal, navigate to `resident-app`, and run:
   ```bash
   flutter run --dart-define=SUPABASE_URL="YOUR_URL" --dart-define=SUPABASE_ANON_KEY="YOUR_KEY"
   ```
   *(If you have multiple devices running, use `flutter run -d <emulator-id> ...`)*

### Instance 2: The Admin (Chrome Browser)
*Admins usually use dashboards on a computer. Running Flutter for the web is incredibly lightweight.*
1. Open a **new** terminal window.
2. Navigate to the project folder (`cd resident-app`).
3. Run the app on Chrome:
   ```bash
   flutter run -d chrome --dart-define=SUPABASE_URL="https://lomrnhgydbbevmtfgxiy.supabase.co" --dart-define=SUPABASE_ANON_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImxvbXJuaGd5ZGJiZXZtdGZneGl5Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzA2MjE2NTQsImV4cCI6MjA4NjE5NzY1NH0.QF-r-2EYQr5UjUhySave4at9VIqXL8T9Wn_PyDBE47E
   ```

### Instance 3: The Security Guard (Edge Browser or Windows Desktop)
*To keep the login session completely separate from the Chrome Admin session, use a different browser like Edge, or an Incognito window.*
1. Open a **third** terminal window.
2. Navigate to the project folder (`cd resident-app`).
3. Run the app on Edge:
   ```bash
   flutter run -d edge --dart-define=SUPABASE_URL="YOUR_URL" --dart-define=SUPABASE_ANON_KEY="YOUR_KEY"
   ```
   *(Alternatively, if your project supports Windows Desktop, you can run `flutter run -d windows ...`. This acts like a native mobile app window but uses very little RAM).*

---

## The "Zero-Emulator" Method (Fastest & Lightest)
If you do not need to test native mobile features (like the camera) and strictly want to test the database logic and UI flows between the 3 users, you can use the Web for everything! This skips Android Studio completely.

1. **Terminal 1 (Admin):** `flutter run -d chrome --dart-define=SUPABASE_URL="YOUR_URL" --dart-define=SUPABASE_ANON_KEY="YOUR_KEY"`
2. **Terminal 2 (Resident):** `flutter run -d edge --dart-define=SUPABASE_URL="YOUR_URL" --dart-define=SUPABASE_ANON_KEY="YOUR_KEY"`
3. **Security:** Open a new **Incognito/Private** window in Chrome or Edge, and copy-paste the `http://localhost:xxxx` URL from Terminal 1.

This method takes **0 extra hard drive space**, runs instantly, and keeps all 3 sessions distinct!

---

## Testing the Live Map (Real-Time Tracking)

To verify the map works perfectly, you need to see a marker move in real-time.

### 1. The Setup
1. **Admin (Chrome):** Log in and navigate to **Security Dashboard** -> **Live Map** (top right icon).
2. **Security Guard (Emulator/Device):** Log in and navigate to **Guard Patrol**.
3. **Start Patrol:** Click the **"Start New Patrol"** button on the guard's device.

### 2. Verifying the Movement
*   **On a Real Device:** Walk around outside. You should see your blue dot move on your own screen, and the Admin should see your "Shield" marker move on their screen.
*   **On an Emulator (Mocking Location):**
    1.  Click the **Three Dots (...)** on the emulator sidebar (Extended Controls).
    2.  Go to **Location**.
    3.  Search for a place or click points on the map.
    4.  Click **"Set Location"** or **"Play Route"**.
    5.  Watch the Admin screen in Chrome. You will see the guard marker move smoothly as you update the emulator's GPS!

### 3. Database Verification
If you want to be 100% sure the data is being saved:
1. Open your **Supabase Dashboard**.
2. Go to **Table Editor** -> `profiles`.
3. Look at the `latitude`, `longitude`, and `last_seen_at` columns for the guard user.
4. These values should update every few seconds while the guard's app is open.

---

## Troubleshooting Checklist

- **Error: `No pubspec.yaml file found.`**
  - **Cause:** You are trying to run the command from the parent directory (e.g., `Desktop\just_in`).
  - **Fix:** Always run `cd resident-app` first in any new terminal window before running `flutter run`.

- **Users logging each other out unexpectedly:**
  - **Cause:** You are running multiple instances in the exact same browser context (e.g., two regular Chrome tabs).
  - **Fix:** Ensure you are using different platforms (Emulator + Chrome + Edge), or use Incognito/Private tabs so the local storage is isolated.
