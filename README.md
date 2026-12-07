# Tell My Tale

Tell My Tale is an offline iPad storybook that helps kids show their parents what happened during their day and how it felt. Kids can draw from scratch, color a classroom scene, or add a mood to their artwork. Families can look back at saved stories together on the same iPad.

## Features

- **Sketchpad** — Draw with PencilKit using a finger or Apple Pencil. Add color, shapes, or speech bubbles.
- **Coloring Book** — Start with an illustrated classroom scene and make it your own.
- **Mood check-in** — Pick an illustrated emotion to capture how the day felt.
- **My Stories** — Revisit saved drawings and coloring pages in a storybook.
- **For Parents** — Open a passcode-protected area to adjust drawing time limits, bedtime settings, and reminders, or export selected artwork.


<img width="400" height="300" alt="Screenshot iPad Pro 13-inch (M5) 12-07-2026 at 2 01 17 PM" src="https://github.com/user-attachments/assets/8d5b3a34-9f57-4a90-b871-bd62a7aefc2c" />
<img width="400" height="300" alt="Screenshot iPad Pro 13-inch (M5) 12-07-2026 at 2 01 25 PM" src="https://github.com/user-attachments/assets/70081827-3543-47d8-a5b2-71473d794707" />
<img width="400" height="300" alt="Screenshot iPad Pro 13-inch (M5) 12-07-2026 at 2 01 49 PM" src="https://github.com/user-attachments/assets/62c7e779-f7e8-4481-85e0-1060128e14a2" />
<img width="400" height="300" alt="Screenshot iPad Pro 13-inch (M5) 12-07-2026 at 2 02 33 PM" src="https://github.com/user-attachments/assets/aff4221f-6e1e-4979-9d52-c5d359563e19" />
<img width="400" height="300" alt="Screenshot iPad Pro 13-inch (M5) 12-07-2026 at 2 02 57 PM" src="https://github.com/user-attachments/assets/08b6c197-656d-4d0e-9a7b-e2b5c4bf5f96" />
<img width="400" height="300" alt="Screenshot iPad Pro 13-inch (M5) 12-07-2026 at 2 03 13 PM" src="https://github.com/user-attachments/assets/4a258032-7636-434c-824b-56daf4aef103" />

## Run locally

1. Clone this repository and open `TellMyTale.xcodeproj` in Xcode.
2. Select the shared `MyApp` scheme and an iPad simulator running iPadOS 26.6 or later.
3. Press **⌘R** to build and run.

To run on a physical iPad, select a development team under **Signing & Capabilities** and keep **Automatically manage signing** enabled.

## Built with

- **SwiftUI** for the app interface and storybook
- **PencilKit** for drawing and editable strokes
- **UserDefaults** for on-device story and settings storage

The core experience works offline without an account or backend. Parents can choose to export artwork through the system share sheet.

## Credits

Created as a team project at the Apple Developer Academy.
- **Project Manager**: QueenTesa Fuggett
- **Design**: Sabrina Araj
- **Design**: Aries Jasper
- **Programming**: Bryce White
- **Programming**: Nor-Addin Al-Quhaif 
