# ☕ Cafe App - Cozy UI & Secure Flutter Experience

[![Flutter Version](https://img.shields.io/badge/Flutter-%E2%89%A5%203.8.1-blue.svg?logo=flutter&logoColor=white&style=flat-square)](https://flutter.dev)
[![Supabase Backend](https://img.shields.io/badge/Supabase-Database%20&%20Auth-darkgreen.svg?logo=supabase&logoColor=green&style=flat-square)](https://supabase.com)
[![Platform](https://img.shields.io/badge/Platforms-Android%20%7C%20iOS%20%7C%20macOS%20%7C%20Windows-lightgrey.svg?style=flat-square)](#)
[![License](https://img.shields.io/badge/License-MIT-orange.svg?style=flat-square)](#)

A premium, resume-worthy Flutter application showcasing advanced UI/UX design paradigms, custom authentication systems, and database security best practices. Designed around a **Soft Pastel Cafe** aesthetic, this app demonstrates how to combine beautiful front-end micro-animations with a robust backend architecture using **Supabase** and **PostgreSQL**.

---

## 📱 UI & UX Showcases

The user interface utilizes soft-toned colors, frosted glass styling (glassmorphism), and physics-based animations to create a dreamy, responsive layout.

| 🔐 Login Screen | 📝 Signup Screen |
| :---: | :---: |
| <img src="assets/screenshots/login_page.png" width="320" alt="Login Page"/> | <img src="assets/screenshots/signup_page.png" width="320" alt="Signup Page"/> |
| **Frosted Glassmorphism UI & Form Validation** | **Real-time Username Availability Checks** |

| 🏠 Home Dashboard | 👤 Profile Settings |
| :---: | :---: |
| <img src="assets/screenshots/home_page.png" width="320" alt="Home Page"/> | <img src="assets/screenshots/profile_page.png" width="320" alt="Profile Page"/> |
| **Pastel UI, Smooth Animations, Community Chats** | **Dynamic Email Modifications & Profile Management** |

| ✉️ Password Reset | 🚪 Logout Dialog |
| :---: | :---: |
| <img src="assets/screenshots/forgot_password_alert.png" width="320" alt="Forgot Password Dialog"/> | <img src="assets/screenshots/logout_alert.png" width="320" alt="Logout Confirm Dialog"/> |
| **Secure OTP Recovery via Verified Contact Email** | **Frosted Overlay Modal Confirmations** |

---

## ✨ Features & Architecture Highlights

### 🎨 Soft Pastel Cozy Design System
Instead of generic UI components, the app features a custom design language utilizing a **Dreamy Cafe** color palette:
*   **Primary Color:** `0xFF9CACC2` (Calming Blue-gray)
*   **Secondary Color:** `0xFFBF9DBF` (Soft Mauve/Pink)
*   **Accent Color:** `0xFFE0CAB1` (Warm Cozy Beige)
*   **Background:** `0xFFFFFBF8` (Warm Off-white Canvas)
*   **Surface / Cards:** `0xFFF4F5DC` (Frosted Cream Surface)

### 🌀 Micro-Animations & Fluid UX
*   **Dynamic Loading States:** Fully integrated loading wrappers, skeleton transitions, and custom spinner feedback during username checks.
*   **Page Transitions:** Screen-load animations using custom `TickerProviderStateMixin` controllers.
*   **Interactive Elements:** Animated floating buttons and soft-pulse notification prompts that react to user inputs in real-time.

### 🔐 Custom Username-Based Authentication
To improve the user onboarding experience, the app features a simplified username-based login workflow, internally powered by standard email auth:
1.  **Implicit Email Generation:** During sign-up, the app converts the user's username (e.g. `john_doe`) into an internal auth email address: `john_doe@noice.auth`.
2.  **Privacy Protection:** The generated `@noice.auth` email remains completely hidden from the user, offering a clean, username-only experience.
3.  **Optional Password Recovery:** Users can link an optional contact email. This is stored securely in a separate profile table and is used only for account recovery, protecting user privacy.

---

## 🛡️ PostgreSQL & Supabase Database Security

This application is built with a **Zero Client-Side Table Access** security model. The client codebase contains **no direct references to database tables**, completely neutralizing SQL injection risks and client-side data tampering.

```mermaid
sequenceDiagram
    participant Flutter App
    participant Supabase RPC (API Gateway)
    participant app_users Table (Restricted)
    
    Note over Flutter App: Zero Direct Table Access
    Flutter App->>Supabase RPC: check_username_availability("alice")
    Supabase RPC-->>Flutter App: returns Boolean
    
    Note over Flutter App: Auth Header Token Attached
    Flutter App->>Supabase RPC: create_user_profile("alice", "alice@email.com")
    Note over Supabase RPC: SECURITY DEFINER Mode (Elevated)
    Supabase RPC->>app_users Table: INSERT INTO app_users (id, username, email)
    app_users Table-->>Supabase RPC: Confirm Insert
    Supabase RPC-->>Flutter App: Returns JSON User Profile
```

### 1. Row Level Security (RLS) Policy
The primary user table `public.app_users` has RLS enabled with a single restrictive policy. No client-side INSERT, UPDATE, or DELETE privileges are granted:

```sql
ALTER TABLE public.app_users ENABLE ROW LEVEL SECURITY;

-- Users can only READ their own profile data
CREATE POLICY "Users can read own data only" ON public.app_users
    FOR SELECT USING (auth.uid() = id);
```

### 2. Complete RPC Abstraction
All read and write database modifications are funneled through secure, server-side PostgreSQL Remote Procedure Call (RPC) functions running under the `SECURITY DEFINER` context (which runs with the privileges of the creator rather than the anonymous API consumer):

*   `check_username_availability(username_input)` - Sanitizes inputs and validates constraints before checking database records.
*   `create_user_profile(username_input, email_input)` - Validates username format (3-20 chars, alphanumeric/underscores) and inserts user profile data on the server side.
*   `get_user_profile()` - Safely fetches the current authenticated user's profile metadata.
*   `update_contact_email(email_input)` - Sanitizes and updates the optional email address.
*   `validate_current_session()` - Server-side validation of JWT claims to verify session integrity.

---

## 📦 Project Directory Structure

```
cafe_app/
├── android/                   # Android-specific runner configurations
├── assets/                    
│   └── screenshots/           # Screenshot image assets used in README
├── ios/                       # iOS-specific runner configurations
├── lib/
│   ├── config/
│   │   └── supabase_config.dart # Supabase client configurations
│   ├── pages/
│   │   ├── home_page.dart     # Cafe community home page with animations
│   │   ├── login_page.dart    # Login screen with validation & alerts
│   │   ├── profile_page.dart  # User profile & contact email settings
│   │   └── signup_page.dart   # Registration page with availability checker
│   ├── services/
│   │   └── auth_service.dart  # Supabase RPC auth layer wrapper
│   ├── theme/
│   │   └── app_theme.dart     # Soft pastel color tokens & styles
│   └── main.dart              # Main application entry point & session wrapper
├── test/
│   └── widget_test.dart       # App widget smoke tests
├── pubspec.yaml               # Package metadata and dependencies
└── supabase_setup.sql         # Supabase database schema & RPC script
```

---

## 🚀 Getting Started

### Prerequisites
*   [Flutter SDK](https://docs.flutter.dev/get-started/install) (version $\ge$ 3.8.1)
*   A [Supabase Account](https://supabase.com/)

### Database Setup
1.  Log in to your Supabase Dashboard and create a new project.
2.  Navigate to the **SQL Editor** tab.
3.  Copy and paste the entire contents of the [supabase_setup.sql](supabase_setup.sql) file.
4.  Run the script to automatically set up the `app_users` table, configuration triggers, and secure RPC functions.

### Flutter Setup
1.  Clone this repository to your local machine:
    ```bash
    git clone https://github.com/your-username/cafe_app.git
    cd cafe_app
    ```
2.  Install project dependencies:
    ```bash
    flutter pub get
    ```
3.  Configure your Supabase environment variables in [lib/config/supabase_config.dart](lib/config/supabase_config.dart):
    ```dart
    static const String supabaseUrl = "YOUR_SUPABASE_PROJECT_URL";
    static const String supabaseAnonKey = "YOUR_SUPABASE_ANON_KEY";
    ```
4.  Launch the application:
    ```bash
    flutter run
    ```

---

## 🧠 Key Technical Takeaways for Resumes
*   **State Management & Streams:** Implemented dynamic auth wrapper using streams (`AuthState` subscription listeners) for automatic user redirection on session change.
*   **Advanced Form Validation:** Implemented multi-stage real-time asynchronous username availability checks debounced on the UI layer.
*   **Security Architecture:** Implemented a secure backend schema using Supabase DB, restricting access with Row-Level Security (RLS) policies and PostgreSQL triggers/RPC abstractions.
*   **Performance Optimization:** Embedded database indexes for usernames and emails, reducing query latency during profile lookups.
*   **Aesthetic UI Implementation:** Created a responsive design with custom glassmorphism overlays and complex `AnimationController` lifecycles.
