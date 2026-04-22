# Smart Clean Table – Bluetooth App Specification

## Overview

A simple mobile Bluetooth app to wirelessly control the **Smart Interactive Cleaning Table** system. The app connects to an HC-05/HC-06 Bluetooth module attached to the Arduino and sends serial commands to start or stop the cleaning motor.

---

## App Name

**SmartClean Controller**

---

## Target Platform

- Android (primary)
- Built using **MIT App Inventor** or **Flutter** (developer's choice)

---

## Bluetooth Communication

| Detail | Value |
|---|---|
| Module | HC-05 or HC-06 |
| Protocol | Classic Bluetooth (SPP – Serial Port Profile) |
| Baud Rate | 9600 |
| Pairing PIN | `1234` (default for HC-05/HC-06) |

---

## Commands Sent by App

| Button | Command String Sent | Arduino Action |
|---|---|---|
| Start Cleaning | `S` | Enables cleaning mode |
| Stop Cleaning | `X` | Disables cleaning mode |

> **Note:** Commands are single ASCII characters sent over Bluetooth serial. The Arduino reads them using `Serial.read()`.

---

## UI Layout

```
┌─────────────────────────────────┐
│       SmartClean Controller     │
│                                 │
│  [ Connect to Device ]          │
│  Status: Not Connected          │
│                                 │
│  ┌───────────────────────────┐  │
│  │      START CLEANING       │  │  ← Green button, sends 'S'
│  └───────────────────────────┘  │
│                                 │
│  ┌───────────────────────────┐  │
│  │       STOP CLEANING       │  │  ← Red button, sends 'X'
│  └───────────────────────────┘  │
│                                 │
│  System Status: [ Idle ]        │
│                                 │
└─────────────────────────────────┘
```

---

## UI Components

### 1. Connect Button
- Label: **"Connect to Device"**
- Action: Opens Bluetooth device list → user selects the HC-05/HC-06 module
- Updates status label to **"Connected"** on success

### 2. Status Label
- Shows current connection state: `Not Connected` / `Connected`

### 3. START CLEANING Button
- Color: **Green**
- On tap: Sends `S` via Bluetooth serial
- System Status updates to: **"Cleaning Active"**
- Disabled if not connected

### 4. STOP CLEANING Button
- Color: **Red**
- On tap: Sends `X` via Bluetooth serial
- System Status updates to: **"Cleaning Stopped"**
- Disabled if not connected

### 5. System Status Label
- Displays current state received back from Arduino (optional)
- States: `Idle` / `Cleaning Active` / `User Detected – Stopped` / `Obstacle Detected – Stopped`

---

## Optional: Feedback from Arduino (Nice to Have)

The Arduino can send back status strings over serial that the app displays:

| Arduino Sends | App Displays |
|---|---|
| `CLEANING` | Cleaning Active |
| `STOPPED` | Cleaning Stopped |
| `USER_DETECTED` | ⚠️ User Detected – Cleaning Paused |
| `OBSTACLE` | ⚠️ Obstacle Too Close – Cleaning Paused |
| `IDLE` | Idle |

---

## Arduino-Side Logic (Reference for Developer)

```cpp
char command;

void loop() {
  if (Serial.available()) {
    command = Serial.read();

    if (command == 'S') {
      cleaningEnabled = true;
    }
    if (command == 'X') {
      cleaningEnabled = false;
      stopMotor();
    }
  }

  if (cleaningEnabled) {
    if (pirDetected || distanceTooClose) {
      stopMotor();
      Serial.println("USER_DETECTED");
    } else {
      runMotor();
      Serial.println("CLEANING");
    }
  }
}
```

---

## Safety Rules (App Must Respect)

- The **Stop button should always be tappable**, even mid-cleaning.
- If Bluetooth disconnects, the Arduino should default to **stop cleaning** (handled on Arduino side with a timeout).
- START button should be visually disabled / greyed out when not connected.

---

## Recommended Build Tool

**MIT App Inventor** – easiest and fastest for a prototype Bluetooth serial app.

- Use `BluetoothClient` component
- Use `Clock` component (optional, for polling feedback)
- Tutorial reference: [appinventor.mit.edu](http://appinventor.mit.edu)

---

## Summary

This app is a minimal, safe Bluetooth controller for the Smart Clean Table prototype. It gives the shop owner or operator full wireless control over the cleaning cycle while the Arduino handles all hardware-level safety logic (PIR + ultrasonic checks).
