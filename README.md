# Tell My Tale

Tell My Tale is an offline iPad storybook that helps kids show their parents what happened during their day and how it felt. Kids can draw from scratch, color a classroom scene, or add a mood to their artwork. Families can look back at saved stories together on the same iPad.

## Features

- **Sketchpad** — Draw with PencilKit using a finger or Apple Pencil. Add color, shapes, or speech bubbles.
- **Coloring Book** — Start with an illustrated classroom scene and make it your own.
- **Mood check-in** — Pick an illustrated emotion to capture how the day felt.
- **My Stories** — Revisit saved drawings and coloring pages in a storybook.
- **For Parents** — Open a passcode-protected area to adjust drawing time limits, bedtime settings, and reminders, or export selected artwork.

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
