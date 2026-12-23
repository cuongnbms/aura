# Aura

A macOS menu bar app that translates or summarizes the text you select in other apps, using Claude. It adds two items to the **Services** menu:

- **Translate to Vietnamese**: translate into Vietnamese
- **Summarize in Vietnamese**: summarize in Vietnamese

## Setup

Requires macOS 14 or later, a Swift 6 toolchain, and a Claude API key.

```sh
scripts/build.sh
open build/Aura.app
```

Click the Aura icon in the menu bar, choose **Claude API key…**, and paste your key. It is stored in the login Keychain.

To use Aura, select text in any app that supports Services, right-click, and choose an item under **Services**.

## Tip: hide Services you don't use

macOS and other apps add their own items to the Services menu. Turn off the ones you don't need so that Aura's are quicker to reach:

1. Open **System Settings → Keyboard → Keyboard Shortcuts… → Services**.
2. Expand the groups (mainly **Text**, also **Files and Folders** and **Searching**) and uncheck what you don't use, for example:
   - Add to Music as a Spoken Track
   - Open
   - Open man Page in Terminal
   - Search man Page Index in Terminal
   - Show in Finder
   - Show Info in Finder
3. Keep **Translate to Vietnamese** and **Summarize in Vietnamese** checked, then click **Done**.

If the menu doesn't change, quit and reopen the app you are using. To restore an item, check it again. Group names may vary between macOS versions.

You can also assign keyboard shortcuts to Aura's two items on the same screen.
