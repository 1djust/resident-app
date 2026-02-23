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
    flutter run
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
- **Clean Project**: `flutter clean`
- **Check Dependencies**: `flutter pub outdated`

### Building
- **Build APK (Android)**: 
  ```bash
  flutter build apk --release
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

