# Aura

A macOS menu bar app that translates or summarizes the text you select in other apps, using Claude. It adds two items to the **Services** menu:

- **Translate with Aura**: translate into your output language, Vietnamese by default
- **Summarize with Aura**: summarize in your output language

## Install

You need:

- macOS 14 or later
- A Swift 6 toolchain, from Xcode or the Command Line Tools (`xcode-select --install`)
- [mise](https://mise.jdx.dev), which runs the project's tasks
- A Claude API key, from the [Claude Console](https://platform.claude.com/settings/keys)

From the project folder:

```sh
mise trust
mise run install
```

This builds Aura, copies it to `/Applications/Aura.app`, replacing any earlier copy, and starts it.

Then click the Aura icon in the menu bar, choose **Claude API key…**, and paste your key. It is stored in the login Keychain.

To update, pull the latest code and run `mise run install` again. Your settings and API key are kept.

Without mise, run `scripts/build.sh`, then `open build/Aura.app`. This runs Aura from the `build` folder.

## Use

Select text in any app that supports Services, right-click, and choose **Translate with Aura** or **Summarize with Aura** under **Services**. The result appears in a panel next to the pointer. Click **Copy** to copy it, or press Esc to close the panel.

## Settings

Click the Aura icon in the menu bar to change these. A change applies from the next translation or summary.

- **Model**: Haiku 5.5 (default), Sonnet 5.6 or Opus 5.6. Sonnet and Opus cost more and may take longer to show the first words.
- **Output language**: Vietnamese (default), English, Japanese, Korean, Chinese (Simplified or Traditional), French, German or Spanish.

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
3. Keep **Translate with Aura** and **Summarize with Aura** checked, then click **Done**.

If the menu doesn't change, quit and reopen the app you are using. To restore an item, check it again. Group names may vary between macOS versions.

You can also assign keyboard shortcuts to Aura's two items on the same screen.

## Development

| Command | What it does |
|---|---|
| `mise run dev` | Build Aura, then restart it from `build/` |
| `mise run build` | Build `build/Aura.app` and register its Services |
| `mise run install` | Build Aura, install it in `/Applications` and start it |
| `mise run test` | Run the unit tests |
| `mise run service:check "Translate with Aura" "some text"` | Check that the running app receives text from a Service |
| `mise run icon:generate` | Render `Resources/AppIcon.svg` into `Resources/AppIcon.icns` |
| `mise run clean` | Remove build output |
