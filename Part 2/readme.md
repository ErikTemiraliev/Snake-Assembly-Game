# PC–Mobile Communication System

## 1. Project Overview

This project implements a simple two-way communication system between a PC and an Android application using **TCP socket communication over Wi-Fi/network**.

The PC runs a Python TCP server, while the Android application acts as a TCP client. Both sides can send and receive text messages.

### Technologies Used

| Component | Technology |
|---|---|
| PC Server | Python 3 |
| Android Client | Kotlin |
| Development Environment | Visual Studio Code, Android Studio |
| Communication Protocol | TCP |
| Data Format | UTF-8 text |
| Server Port | 5000 |

## 2. Project Structure

The communication project contains two main parts:

```text
PCMobileCommunication/
│
├── PCMobileCommunicationServer/
│   └── server.py
│
└── PCMobileCommunication/
    ├── app/
    │   └── src/
    │       └── main/
    │           ├── java/
    │           │   └── com/example/pcmobilecommunication/
    │           │       └── MainActivity.kt
    │           ├── res/
    │           │   └── layout/
    │           │       └── activity_main.xml
    │           └── AndroidManifest.xml
    │
    ├── build.gradle.kts
    └── settings.gradle.kts
```

*Note: The actual Android project may contain additional Gradle configuration and resource files.*

## 3. System Architecture

The system uses a client-server architecture.

- **PC Server:** Listens for incoming TCP connections and handles message sending and receiving.
- **Android Client:** Connects to the PC server and provides a graphical interface for exchanging messages.

Communication settings:

| Configuration | Value |
|---|---|
| Protocol | TCP |
| Server IP (Android Emulator) | `10.0.2.2` |
| Server Port | `5000` |
| Encoding | UTF-8 |

`10.0.2.2` is a special address that allows the Android Studio emulator to access the host PC.

## 4. Requirements

Before running the project, install:

1. Python 3
2. Android Studio
3. Android SDK
4. An Android emulator (or a physical Android device)

No additional Python packages are required. The Python server uses built-in libraries.

## 5. How to Run the Project

### Step 1: Clone the Repository

Clone the group repository:

```bash
git clone <GROUP_REPOSITORY_URL>
```

Open the cloned project folder.

### Step 2: Start the Python TCP Server

Open the `PCMobileCommunicationServer` folder in Visual Studio Code or a terminal.

Run:

```bash
python server.py
```

If your system uses the Python launcher, you can also run:

```bash
py server.py
```

The server should display:

```text
================================
     PC Mobile Messenger
================================
Server listening on port 5000
Waiting for Android connection...
```

Keep this terminal running.

### Step 3: Open the Android Project

1. Open Android Studio.
2. Select **Open**.
3. Select the `PCMobileCommunication` Android project folder.
4. Wait for Gradle synchronization to finish.
5. Start an Android emulator, such as the Pixel emulator.
6. Wait until the emulator finishes booting.

### Step 4: Run the Android Application

1. Select the `app` run configuration.
2. Select the running Android emulator.
3. Click **Run**.
4. Wait for the application to launch.

The Android application should connect to the Python server automatically.

The server terminal should display a connection message similar to:

```text
Android connected: ('127.0.0.1', 12345)
```

The Android interface should display:

```text
Connected
```

### Step 5: Test Two-Way Communication

**Test A: PC to Android**

In the Python server terminal, enter:

```text
PC: Hello from PC!
```

The message should appear in the Android application's message history.

**Test B: Android to PC**

In the Android application:

1. Enter a message in the input field.
2. Click **Send**.

The Python server terminal should display the message received from Android.

Example:

```text
Android: Hello from Android!
```

If both tests work, two-way communication has been established successfully.

## 6. Important Notes

### Android Emulator IP Address

The Android application uses:

```kotlin
private const val SERVER_HOST = "10.0.2.2"
private const val SERVER_PORT = 5000
```

Do not replace `10.0.2.2` with `127.0.0.1` when using the Android Studio emulator. The emulator has its own network environment, and `10.0.2.2` is the address used to reach the host PC.

### Physical Android Device

If using a real Android phone instead of an emulator:

1. Connect the phone and PC to the same Wi-Fi network.
2. Find the PC's local IPv4 address using:

```bash
ipconfig
```

3. Replace `10.0.2.2` in `MainActivity.kt` with the PC's IPv4 address.
4. Allow Python through Windows Firewall on the appropriate private network if prompted.

The server listens on `0.0.0.0`, allowing connections through the PC's network interfaces.

### Connection Troubleshooting

If the Android application cannot connect:

- Make sure the Python server is running first.
- Check that the server is listening on port `5000`.
- Verify that the IP address in `MainActivity.kt` is correct.
- Check Windows Firewall if the connection is blocked.
- Restart the Python server before trying another connection if the previous session has ended.

To stop the Python server, enter:

```text
exit
```

Then press Enter.

## 7. Implementation Summary

The project demonstrates basic PC–mobile communication using TCP sockets.

The Python server handles incoming connections and message transmission, while the Kotlin Android application provides the user interface and TCP client functionality.

The final implementation supports:

- TCP connection establishment.
- PC-to-Android message transmission.
- Android-to-PC message transmission.
- UTF-8 text encoding and decoding.
- Connection status display.
- Basic connection closure handling.

**Result:** Successful two-way text communication between a Windows PC and an Android emulator.