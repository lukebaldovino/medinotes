# MediNotes — Mobile Medical Records, Sharing & Doctor Portal (MVP)

A patient-centered mobile application designed to help patients organize and manage their personal medical records, discover healthcare providers, and securely share records with doctors through role-based portals — **100% offline-first**.

---

## 1. Project Overview

MediNotes provides patients with a portable, private, and offline-first vault for their health information, along with a dedicated **Healthcare Provider (Doctor) Portal** for read-only consultation access. Users can sign in as a Patient or Doctor, manage their medical profile, track prescriptions and diagnostic results, attach PDFs and photos, find local doctors, record consultation history, and generate time-limited sharing codes for doctors.

### Core Architectural Principles
- **Offline First**: All data—including user accounts, medical records, and sharing sessions—is stored locally in SQLite; zero internet connection is required.
- **Role-Based Access & Local Security**: Local authentication uses salted SHA-256 password hashes (`PasswordHasher`) stored in SQLite (`users` table) and persists active sessions in `flutter_secure_storage`. Patients and Doctors are routed to separate portals.
- **Patient-Controlled Record Sharing**: Patients explicitly select which records to share and for how long (1 Hour, 24 Hours, or 7 Days), and can revoke access at any time. Doctors receive read-only access to authorized records only.
- **Physical File Separation**: Document binaries (PDFs, JPGs, PNGs) are stored in the application's sandboxed local documents directory; SQLite stores only structured metadata and relative file paths.
- **Relative Path Storage**: Storing relative paths (e.g. `medical_records_files/record_123.pdf`) protects against device sandbox path UUID changes across OS updates and reboots.
- **Separation of Concerns**: UI widgets communicate exclusively through **Providers**, which call **Repositories** / **Services**, which coordinate with the **SQLite Database** (`DatabaseHelper`) and **Local File Storage** (`FileStorageService`).

---

## 2. Technology Stack

- **Framework**: [Flutter](https://flutter.dev) (Dart SDK `>=3.13.0 <4.0.0`)
- **UI Framework & Theming**: Material 3 Design (`material_ui: ^1.1.0`)
- **State Management**: [`provider: ^6.1.2`](https://pub.dev/packages/provider)
- **Local Database**: [`sqflite: ^2.4.1`](https://pub.dev/packages/sqflite) with [`path: ^1.9.1`](https://pub.dev/packages/path)
- **Authentication & Security**: [`crypto: ^3.0.6`](https://pub.dev/packages/crypto) (salted SHA-256 hashing) and [`flutter_secure_storage: ^9.2.2`](https://pub.dev/packages/flutter_secure_storage) (session persistence)
- **QR Code Sharing**: [`qr_flutter: ^4.1.0`](https://pub.dev/packages/qr_flutter) & [`mobile_scanner: ^6.0.0`](https://pub.dev/packages/mobile_scanner)
- **Local File Storage**: [`path_provider: ^2.1.5`](https://pub.dev/packages/path_provider)
- **Document Selection**: [`file_picker: ^8.1.7`](https://pub.dev/packages/file_picker)
- **Image Selection**: [`image_picker: ^1.1.2`](https://pub.dev/packages/image_picker)
- **Document Viewing**: [`open_filex: ^4.6.0`](https://pub.dev/packages/open_filex)
- **Date Formatting**: [`intl: ^0.20.2`](https://pub.dev/packages/intl)

---

## 3. Application Architecture & Folder Structure

```
lib/
├── main.dart                                    # App entry point, MultiProvider setup, AuthWrapper
├── core/
│   ├── constants/
│   │   ├── app_colors.dart                      # Design palette & medical tokens
│   │   └── app_constants.dart                   # Blood types, categories, specialties
│   ├── database/
│   │   ├── database_helper.dart                 # SQLite singleton, DDL, migrations, demo seeds
│   │   ├── database_migrations.dart             # Forward-only schema migrations (v1 -> v2)
│   │   └── database_tables.dart                 # Table & column name constants
│   ├── security/
│   │   └── password_hasher.dart                 # Random salt generation & SHA-256 verification
│   ├── storage/
│   │   └── file_storage_service.dart            # Managed sandboxed file operations
│   └── widgets/
│       ├── custom_text_field.dart               # Form input field with validation
│       ├── empty_state_view.dart                # Responsive empty state placeholder
│       ├── confirmation_dialog.dart             # Delete / revoke confirmation modal
│       └── category_badge.dart                  # Categorization chip/badge
├── models/
│   ├── patient.dart                             # Patient profile domain model
│   ├── record_category.dart                     # Category model (Prescriptions, Labs, etc.)
│   ├── medical_record.dart                      # Medical record domain model
│   ├── doctor.dart                              # Doctor profile domain model
│   └── visit.dart                               # Consultation visit domain model
├── repositories/
│   ├── patient_repository.dart                  # Patient SQLite CRUD
│   ├── medical_record_repository.dart           # Records CRUD, search, filter
│   ├── doctor_repository.dart                   # Doctor queries & favorites
│   └── visit_repository.dart                    # Visit history queries with joins
├── providers/
│   ├── patient_provider.dart                    # Patient state & calculated age/initials
│   ├── record_provider.dart                     # Records timeline, category filters, search
│   ├── doctor_provider.dart                     # Doctor directory & specialty filters
│   └── visit_provider.dart                      # Consultations history state
└── features/
    ├── auth/
    │   ├── models/user_role.dart                # UserRole enum (patient, doctor) & AuthResult
    │   ├── providers/auth_provider.dart         # Sign in, sign out & session restoration
    │   ├── services/auth_service.dart           # LocalAuthService (SQLite + Secure Storage)
    │   └── screens/
    │       ├── role_selection_screen.dart       # Portal picker & quick demo login buttons
    │       ├── patient_login_screen.dart        # Patient email/password sign-in form
    │       └── doctor_login_screen.dart         # Healthcare provider email/password sign-in
    ├── navigation/
    │   └── main_navigation_screen.dart          # Patient 4-tab bottom navigation shell
    ├── dashboard/
    │   ├── screens/dashboard_screen.dart        # Metrics, greeting, quick actions, recent records
    │   └── widgets/                             # StatCard, QuickActionButton
    ├── profile/
    │   ├── screens/                             # PatientProfileScreen, EditProfileScreen
    │   └── widgets/allergy_card.dart            # High-visibility allergy alert card
    ├── records/
    │   ├── screens/                             # RecordsListScreen, AddEditRecordScreen, RecordDetailsScreen
    │   └── widgets/                             # RecordListTile, AttachmentPreviewCard
    ├── sharing/
    │   ├── providers/sharing_provider.dart      # Sharing session state & revocation
    │   ├── services/sharing_service.dart        # MED-XXXX code generation & SQLite sessions
    │   ├── screens/                             # ShareRecordsScreen, ActiveSessionsScreen
    │   └── widgets/qr_code_dialog.dart          # QR code & access code modal
    ├── doctor_dashboard/
    │   ├── providers/doctor_dashboard_provider.dart # Claims codes & loads active patient sessions
    │   └── screens/
    │       ├── doctor_dashboard_screen.dart     # Doctor portal home & code verification
    │       └── patient_record_viewer_screen.dart # Read-only patient details & shared records
    ├── doctors/
    │   ├── screens/                             # DoctorDirectoryScreen, DoctorDetailsScreen
    │   └── widgets/doctor_list_card.dart        # Doctor directory card
    └── visits/
        ├── screens/                             # VisitsScreen, AddEditVisitScreen
        └── widgets/visit_list_tile.dart         # Consultation history card
```

---

## 4. How to Use: Login, Record Sharing & Doctor Interface

### A. Logging In (Role Selection & Portals)

When the app launches without an active session, `AuthWrapper` displays the **Role Selection** screen (`Select User Portal`).

#### Option 1: Quick Demonstration Logins (Fastest)
At the bottom of the Role Selection screen under **Quick Demonstration Logins**, tap either button to sign in immediately using pre-seeded demo accounts:
- **Log in as Patient Demo** — Opens the 4-tab Patient Portal as *Juan Dela Cruz* (`patient.demo@medinotes.test`).
- **Log in as Doctor Demo** — Opens the Doctor Portal Dashboard as *Dr. Maria Santos, MD* (`doctor.demo@medinotes.test`).

#### Option 2: Manual Sign-In via Portal Screens
1. Tap **Patient Portal** (for patients) or **Healthcare Provider Portal** (for doctors).
2. Enter your email and password, or tap **Autofill Demo Credentials** to populate the form:
   - **Patient Demo**: `patient.demo@medinotes.test` / `Demo1234!`
   - **Doctor Demo**: `doctor.demo@medinotes.test` / `Demo1234!`
3. Tap **Sign In as Patient** or **Sign In as Healthcare Provider**.
   - *Note*: Role verification is enforced—signing into the Patient screen with a Doctor account (or vice versa) displays a role-mismatch message.
   - Your session stays active across app restarts via secure storage until you sign out.

#### Signing Out
- **Patient Portal**: Open the **Profile** tab, scroll to the bottom, and tap **Sign Out of Patient Account**.
- **Doctor Portal**: Tap the **Sign Out** icon in the top-right corner of the **Doctor Portal Dashboard** app bar.

---

### B. Sharing Records as a Patient

Before a doctor can inspect new records, the patient generates a temporary sharing code:
1. Sign in to the **Patient Portal** and go to the **Profile** tab.
2. Tap **Share Medical Records**.
3. **Select Access Duration**: Choose **1 Hour**, **24 Hours**, or **7 Days**.
4. **Select Medical Records**: Check the specific records you want to share (or tap **Select All**).
5. Tap **Generate Access Code** to create a `MED-XXXX` code and QR code dialog (`Record Sharing Code`).
6. Share the displayed code (e.g., `MED-8942`) with your doctor.

#### Managing or Revoking Active Access
1. In **Share Medical Records**, tap the history icon (top-right) to open **Manage Sharing Access**.
2. Review all **ACTIVE**, **EXPIRED**, and **REVOKED** sessions along with their countdown timers.
3. Tap **Show QR** to display the code again, or tap **Revoke Access** → **Revoke Now** to immediately block doctor access.

---

### C. Using the Doctor Interface (Healthcare Provider Portal)

Signing in as a Healthcare Provider launches `DoctorDashboardScreen` (**Doctor Portal Dashboard**), which provides a read-only clinical view of patient-authorized records:

1. **Claim a Patient Access Code**:
   - In the **Access Patient Medical Records** card, enter the patient's sharing code (e.g., the pre-seeded `MED-8942` or a newly generated `MED-XXXX` code).
   - Tap **Verify**. If valid, active, and not expired or revoked, the patient session appears under **Shared Patient Records**.
2. **Browse Active Shared Sessions**:
   - Each card under **Shared Patient Records** shows the patient's name, blood type, date of birth, number of shared records, and remaining access time (`Expires in Xh Ym`).
   - Pull down on the dashboard at any time to refresh active sessions (expired or revoked sessions automatically disappear).
3. **Inspect Patient Details & Records (Read-Only)**:
   - Tap any patient session card to open the **Patient Record Viewer** (badged `READ ONLY`).
   - Review the patient's summary card: Sex, DOB, Blood Type, Contact Number, and highlighted **Allergies** banner.
   - Scroll through **Authorized Shared Records** (sorted newest first) with category badges, descriptions, doctor/facility info, and an **Open Attachment** button to open attached PDFs or images in the device's system viewer.

---

## 5. SQLite Database Schema

Foreign key constraints are enforced on connection via `PRAGMA foreign_keys = ON;` (Schema Version `2`).

### 1. `users` Table
Stores local authentication credentials with salted SHA-256 hashes and user roles (`patient` or `doctor`).
```sql
CREATE TABLE users (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  email TEXT NOT NULL UNIQUE,
  password_hash TEXT NOT NULL,
  password_salt TEXT NOT NULL,
  role TEXT NOT NULL,
  created_at TEXT NOT NULL
);
```

### 2. `patients` Table
Stores the local patient profile linked to `users`.
```sql
CREATE TABLE patients (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER UNIQUE,
  full_name TEXT NOT NULL,
  birth_date TEXT NOT NULL,
  sex TEXT NOT NULL,
  blood_type TEXT,
  contact_number TEXT,
  emergency_contact TEXT,
  allergies TEXT,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
);
```

### 3. `record_categories` Table
Pre-seeded with: *Prescriptions*, *Lab Results*, *Imaging & Scans*, *Vaccinations*, *Clinical Notes*, *General*.
```sql
CREATE TABLE record_categories (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL UNIQUE,
  icon TEXT NOT NULL
);
```

### 4. `medical_records` Table
Stores manual records, classifications, and relative file paths.
```sql
CREATE TABLE medical_records (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  category_id INTEGER NOT NULL,
  description TEXT,
  record_date TEXT NOT NULL,
  doctor_name TEXT,
  facility_name TEXT,
  file_path TEXT,
  file_type TEXT,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  FOREIGN KEY (category_id) REFERENCES record_categories (id) ON DELETE RESTRICT
);

CREATE INDEX idx_medical_records_date ON medical_records (record_date DESC);
```

### 5. `doctors` Table
Pre-seeded with sample healthcare providers across diverse specialties, optionally linked to a `users` login account.
```sql
CREATE TABLE doctors (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER UNIQUE,
  full_name TEXT NOT NULL,
  specialty TEXT NOT NULL,
  clinic_name TEXT NOT NULL,
  address TEXT NOT NULL,
  contact_number TEXT NOT NULL,
  description TEXT,
  image_path TEXT,
  is_favorite INTEGER NOT NULL DEFAULT 0,
  FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE SET NULL
);

CREATE INDEX idx_doctors_specialty ON doctors (specialty);
```

### 6. `visits` Table
Tracks patient consultations and clinic visits, with optional doctor association.
```sql
CREATE TABLE visits (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  doctor_id INTEGER,
  visit_date TEXT NOT NULL,
  reason TEXT NOT NULL,
  diagnosis TEXT,
  notes TEXT,
  created_at TEXT NOT NULL,
  FOREIGN KEY (doctor_id) REFERENCES doctors (id) ON DELETE SET NULL
);
```

### 7. `sharing_sessions` & `shared_records` Tables
Tracks time-limited patient sharing codes (`MED-XXXX`), revocation flags, and the specific records authorized in each session.
```sql
CREATE TABLE sharing_sessions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  patient_id INTEGER NOT NULL,
  access_code TEXT NOT NULL UNIQUE,
  doctor_id INTEGER,
  expires_at TEXT NOT NULL,
  is_revoked INTEGER NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL,
  FOREIGN KEY (patient_id) REFERENCES patients (id) ON DELETE CASCADE,
  FOREIGN KEY (doctor_id) REFERENCES doctors (id) ON DELETE SET NULL
);

CREATE TABLE shared_records (
  sharing_session_id INTEGER NOT NULL,
  record_id INTEGER NOT NULL,
  PRIMARY KEY (sharing_session_id, record_id),
  FOREIGN KEY (sharing_session_id) REFERENCES sharing_sessions (id) ON DELETE CASCADE,
  FOREIGN KEY (record_id) REFERENCES medical_records (id) ON DELETE CASCADE
);

CREATE INDEX idx_sharing_sessions_code ON sharing_sessions (access_code);
```

---

## 6. Getting Started & Development

### Prerequisites
- Flutter SDK (Dart `>=3.13.0 <4.0.0`) with Android toolchain
- Android Studio or VS Code with Flutter extension
- An Android Emulator (API 30+) or physical device

### Installation & Run
1. Fetch dependencies:
   ```bash
   flutter pub get
   ```
2. Run code analysis (verifies zero lint warnings/errors):
   ```bash
   flutter analyze
   ```
3. Run the automated test suite:
   ```bash
   flutter test
   ```
4. Launch the application:
   ```bash
   flutter run
   ```

---

## 7. Testing & Visible Verification

All features can be tested directly on the device or emulator:
1. **Role-Based Login & Session Persistence**: Sign in via **Patient Portal** or **Healthcare Provider Portal** (or Quick Demo Logins); verify wrong-role logins are rejected; restart the app to confirm the session persists; tap **Sign Out** to return to the Role Selection screen.
2. **Patient Profile**: View or edit profile details in the **Profile** tab; verify name, blood type, and allergy alerts appear on the Dashboard; restart app to confirm data persists.
3. **Medical Records & Attachments**: Add records with PDF or camera/gallery attachments; verify chronological ordering (`record_date DESC`), search by title, category filter chips, system file viewing, and file cleanup on delete.
4. **Record Sharing & Doctor Interface**: In the Patient Portal (**Profile → Share Medical Records**), generate a `MED-XXXX` access code; sign out and log in as **Doctor Demo**; verify the seeded code (`MED-8942`) or your new code in the **Doctor Portal Dashboard**; open the read-only **Patient Record Viewer** to inspect allergies and shared records; sign back in as Patient and **Revoke Access** in **Manage Sharing Access** to confirm the doctor can no longer view the session.
5. **Doctor Discovery & Consultation History**: In the Patient Portal, browse **Find Doctors** by specialty/search and toggle favorites; log and review visits via Dashboard quick actions or a Doctor's detail page.

