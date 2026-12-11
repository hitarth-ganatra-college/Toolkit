# 🛠️ Toolkit

> A modern, offline-first productivity powerhouse for Flutter featuring grouped task management, intelligent habit tracking with custom/auto schedules, exact reminder alarms, and a Google Calendar–inspired dashboard.

---

## 📸 Screenshots & Previews

<!-- Place your screenshots in the assets/screenshots/ directory (e.g. assets/screenshots/dashboard.png) -->

<div align="center">
  <table>
    <tr>
      <td align="center" width="25%">
        <img src="assets/screenshots/dashboard.png" alt="Dashboard Screen" width="220"/><br/>
        <b>Dashboard & Day Strip</b>
      </td>
      <td align="center" width="25%">
        <img src="assets/screenshots/tasks.png" alt="Tasks & Groups" width="220"/><br/>
        <b>Task Groups & Lists</b>
      </td>
      <td align="center" width="25%">
        <img src="assets/screenshots/habits.png" alt="Habits & Streaks" width="220"/><br/>
        <b>Habit Tracker & Progress</b>
      </td>
      <td align="center" width="25%">
        <img src="assets/screenshots/calendar.png" alt="Calendar View" width="220"/><br/>
        <b>Google Calendar View</b>
      </td>
    </tr>
    <tr>
      <td align="center" width="25%">
        <img src="assets/screenshots/habit_detail.png" alt="Habit Heatmap Detail" width="220"/><br/>
        <b>Habit Heat-Map & Stats</b>
      </td>
      <td align="center" width="25%">
        <img src="assets/screenshots/task_form.png" alt="Task Form & Reminders" width="220"/><br/>
        <b>Task Form & Reminders</b>
      </td>
      <td align="center" width="25%">
        <img src="assets/screenshots/habit_form.png" alt="Habit Scheduler" width="220"/><br/>
        <b>Auto & Custom Scheduler</b>
      </td>
      <td align="center" width="25%">
        <img src="assets/screenshots/settings.png" alt="Settings & Dark Mode" width="220"/><br/>
        <b>Settings & Sound Picker</b>
      </td>
    </tr>
  </table>
</div>

---

## ✨ Features

### 📋 Immense Task Management
- **Task Groups**: Categorize your tasks into default groups (*Personal*, *Work*, *Home*) or create unlimited custom groups with personalized icons and colors.
- **Detailed Task Configuration**: Due dates, exact time, priority levels (Low, Medium, High), descriptions, and multiple pre-event reminder offsets.
- **Interactive Checklist**: Strike-through animation on completion, swipe-to-edit, and swipe-to-delete.
- **Collapsible Completed Views & Reordering**: Drag-and-drop to organize groups and tasks with ease.

### 🔁 Habit Tracker with Auto & Custom Scheduling
- **Flexible Frequencies**: Daily, Weekly (1–7 days/week), or Monthly targets.
- **Smart Auto-Distribution**: Select `3 days/week` and Toolkit automatically spaces them out (e.g. *Monday, Wednesday, Friday*).
- **Custom Overrides**: Freely select custom days of the week (e.g. *Monday, Thursday, Sunday*) via an interactive 7-day selector.
- **Goal Progress Tracking**: 
  - Set target goals (e.g., 13 days goal).
  - Visual progress bar: `10 / 13 days completed · 3 left`.
  - Automatic failure detection: Missed scheduled days are surfaced in red (`⚠ 3 failed days`).
  - Streak badges (Current streak 🔥 and All-time record 🏆).
  - 3-Month heat-map calendar showing completed, missed, and scheduled days.

### ⏰ Exact Reminders & Local Notifications
- **Timezone-Aware Alarms**: Exact local push notifications scheduled before tasks (`15 min before`, `1 hour before`, or custom offset).
- **Recurring Habit Alarms**: Automatic repeating alarms matching habit scheduled days.
- **Custom Notification Sounds**: Pick your favorite sound tone in Settings with fallback to device default.
- **Zero Cloud Dependence**: Powered by `flutter_local_notifications` and Android's `workmanager` — completely private and offline.

### 📅 Google Calendar–Style Dashboard
- **7-Day Strip**: Horizontally scrollable day navigator with event indicator dots.
- **Today's Overview**: Compact, one-tap cards for today's tasks and habits right on the home screen.
- **Upcoming Agenda**: Look ahead over the next 7 days grouped by relative dates (*Today*, *Tomorrow*, *Weekday*).
- **Full Calendar**: Switch between Month and Week formats with colored markers and day agenda list below.

### 🎨 Material 3 & Customization
- **Modern Theme**: Clean Teal & Cyan accent palette with Nunito typography.
- **Dark Mode Support**: Seamless toggle between Light, Dark, and System modes.

---

## 🏗️ Architecture

Toolkit is built with clean architecture and reactive state management:

```
lib/
├── app/
│   ├── router.dart               # GoRouter declarative navigation
│   └── theme.dart                # Material 3 Theme & Color tokens (Teal/Cyan)
├── core/
│   ├── database/
│   │   ├── database_helper.dart  # SQLite initialization, foreign keys & FFI
│   │   └── dao/                  # TaskDao, GroupDao, HabitDao
│   ├── notifications/
│   │   └── notification_service.dart # Local exact alarms & repeating notifications
│   └── utils/
│       ├── app_date_utils.dart   # Date formatting & relative labels
│       └── habit_schedule_utils.dart # Scheduling algorithms, streak & failure tracking
├── models/                       # Task, TaskGroup, Habit, HabitLog, Reminder
├── providers/                    # Riverpod AsyncNotifiers & FutureProviders
└── features/
    ├── dashboard/                # Home dashboard, day strip & summary cards
    ├── tasks/                    # Task groups, task detail, forms & tiles
    ├── habits/                   # Habit cards, heat-map, streak badges & forms
    ├── calendar/                 # TableCalendar month & week views with event markers
    ├── reminders/                # Reusable reminder chip selector
    └── settings/                 # Theme switch, sound picker & permissions
```

---

## 🚀 Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (3.18.0 or newer)
- Android Studio / Android SDK (API 34+ recommended)
- **Windows Users**: Ensure **Developer Mode** is enabled (`ms-settings:developers`) to support Flutter's package symlinks.

### Installation

1. **Clone the repository**:
   ```bash
   git clone https://github.com/your-username/toolkit.git
   cd toolkit
   ```

2. **Install dependencies**:
   ```bash
   flutter pub get
   ```

3. **Run unit tests**:
   ```bash
   flutter test
   ```

4. **Launch the application**:
   ```bash
   flutter run
   ```

---

## 📁 Adding Custom Screenshots

To populate the screenshots table above:
1. Create the screenshot folder:
   ```bash
   mkdir -p assets/screenshots
   ```
2. Take screenshots of the following screens from the running app and save them with these exact filenames:
   - `dashboard.png` — Main dashboard showing the 7-day strip and summary cards
   - `tasks.png` — Tasks tab showing the groups and progress
   - `habits.png` — Habits tab showing active habit cards and streak badges
   - `calendar.png` — Calendar tab showing month/week view
   - `habit_detail.png` — Habit detail view with the 3-month heat-map and goal progress
   - `task_form.png` — Creating a new task with reminders
   - `habit_form.png` — Creating a habit with auto/custom day distribution
   - `settings.png` — Settings screen showing theme mode and sound options

---

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.
