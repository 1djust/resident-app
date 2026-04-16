# Resident App (Just In)

A comprehensive residential community management application built with **Flutter** and **Supabase**. This app serves Residents, Security Guards, and Administrators.

## Table of Contents
1.  [Features](#features)
2.  [User Roles](#user-roles)
3.  [Getting Started](#getting-started)
4.  [Project Structure](#project-structure)
5.  [Administration](#administration)
6.  [Useful Commands](#useful-commands)

---

## Features

### 🏢 For Residents
- **Dashboard**: View community announcements, upcoming events, and quick actions.
- **Visitor Management**: Invite guests, generate pass codes, and track visitor history.
- **Service Requests**: Log maintenance issues or service requests directly to management.
- **Emergency**: Quick access to emergency contacts and panic button.

### 👮‍♂️ For Security Guards
- **Check-in/Out**: Validate visitor codes and log entry/exit times.
- **Patrol Logs**: Digital logging of patrol rounds and incidents.
- **Shift Management**: Clock in/out functionality.
- **Notifications**: Real-time alerts for expected visitors or emergencies.

### 👨‍💼 For Administrators
- **Dashboard**: High-level overview of occupancy, security status, and open requests.
- **User Management**: Approve new residents, manage guard accounts, and role assignment.
- **Content Management**: Post announcements, events, and important documents.
- **Reports**: Generate reports on visitor traffic, incident logs, and service turnaround times.

---

## User Roles

The application supports three primary roles:
1.  **Resident**: Standard user living in the community. Requires admin approval upon sign-up.
2.  **Security Guard**: Staff responsible for gate access and patrols. Accounts are typically created by Admins.
3.  **Admin / Property Manager**: Super-users with access to all management features.

---

## Getting Started

### Prerequisites
- **Flutter SDK**: [Install Flutter](https://docs.flutter.dev/get-started/install)
- **Dart SDK**: Included with Flutter.
- **Supabase Project**: You need a running Supabase instance (cloud or local).

### Installation
1.  **Clone the repository**:
    ```bash
    git clone https://github.com/yourusername/just_in.git
    ```
2.  **Install Dependencies**:
    ```bash
    flutter pub get
    ```
3.  **Configuration**:
    Ensure `lib/core/config/backend_config.dart` contains your Supabase URL and Anon Key.

4.  **Run the App**:
    ```bash
    flutter run --dart-define=SUPABASE_URL=YOUR_SUPABASE_URL --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY
    ```

---

## Project Structure

The project follows a feature-based architecture:

- `lib/core/`: Core utilities, services (Supabase), theme, and configuration.
- `lib/presentation/features/`: Feature-specific code grouped by domain:
    - `admin/`: Dashboard, user management, reports.
    - `guard/`: Check-in scanner, logs.
    - `resident/`: Visitor invites, profile.
    - `onboarding/`: Login, sign-up, role selection.
    - `services/`: Maintenance requests.
- `lib/presentation/widgets/`: Reusable UI components.

---

## Administration

### Managing Users
New residents sign up as "Pending". Admins must approve them to grant access.
1.  Log in as an Admin.
2.  Go to **Dashboard > Pending Approvals**.
3.  Review the list and click **Approve** or **Reject**.

### Creating an Admin User
To bootstrap the first admin account, use the provided script:

```bash
dart run create_admin_user.dart
```
Follow the prompts to create a new user or promote an existing one.

---

## Useful Commands

### Development
- **Run App**: `flutter run`
- **Hot Reload**: Press `r` in the terminal where the app is running to quickly view UI changes.
- **Hot Restart**: Press `R` in the terminal where the app is running to fully restart the app and reset state.
- **Clean Project**: `flutter clean`
- **Check Dependencies**: `flutter pub outdated`

### Building
- **Build APK (Android) with Supabase Credentials**: 
  The app requires your Supabase credentials to be passed at build time.
  ```bash
  flutter build apk --release --dart-define=SUPABASE_URL=YOUR_SUPABASE_URL --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY
  ```
  Output: `build/app/outputs/flutter-apk/app-release.apk`

### Utilities
- **Check Database Schema**: 
  ```bash
  dart run check_schema.dart
  ```
- **Create Admin User**: 
  ```bash
  dart run create_admin_user.dart
  ```

### Version Control (Git)
When managing your codebase in a Git-integrated IDE (like VS Code), you will frequently use the **Checkout Branch** menu to switch contexts. Here is a quick reference for those options:

- **Create new branch...**: Creates a brand new branch based on your *current* codebase. Use this when starting work on a new feature or bug fix to keep your main code safe.
- **Create new branch from...**: Creates a new branch, but allows you to select a specific older branch or point in history to start from.
- **Checkout detached...**: An advanced option that lets you inspect older versions of your code without creating a new branch. Use with caution.
- **main (e.g., acdf21b)**: Your primary, working version of the app. Selecting this switches your current working files back to the `main` branch. The alphanumeric string (`acdf21b`) is the unique ID (hash) of the latest commit.
- **origin/main**: This represents the remote version of the `main` branch that is stored on the server (like GitHub or GitLab).

