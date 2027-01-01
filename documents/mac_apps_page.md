{#mac-apps}

# Mac Apps

#### The same app, in a window of its own.

Vapor can show your app in a Mac window, without a browser. Your pages become AppKit views, the parts that other Mac apps are made of. You write nothing twice: the site and the Mac app are built from the same code.

**This is experimental.** A good part of Vapor works, and [the rest](#not-yet) is listed below. Read that list before you plan an app on it.

You need a Mac, both to build the app and to run it.

[Notes](/examples/notes) is a complete app that runs in both.

{#run-it}

## Running It

%metal vapor run --mac

This opens your app in a window. When you change a file it builds again, and swaps the window once the build has succeeded. The app starts over then, so what you typed into it is gone.

`metal vapor build --mac` only builds it, into `zig-out/macos`. Without Metal, use Zig:

%zig build run-macos

`zig build macos` only builds. `zig build` still builds the site.

{#add-mac-app}

## Adding It to an App

Apps made with `metal vapor create` have this in their `build.zig`. In an older app, add it:

```zig build in:mac-build
_ = @import("vapor").addMacApp(b, .{
    .name = "my_app",
    .root_source_file = b.path("src/main.zig"),
    .config = b.path("src/config.zig"),
    .theme = b.path("src/Theme.zig"),
    .optimize = optimize,
});
```

These five are required. The other options all have a default:

| Option            | Default       | What it is                                                                  |
| ----------------- | ------------- | --------------------------------------------------------------------------- |
| `title`           | `name`        | In the title bar and the menu                                               |
| `width`           | `960`         | Width of the window the first time the app opens                            |
| `height`          | `640`         | Its height then                                                             |
| `files`           | none          | Files and folders to build in                                               |
| `fonts`           | none          | Font files, for an icon font or one that template.html loads                |
| `font_family`     | system font   | The font of texts that name none                                            |
| `icon_css`        | none          | The stylesheet of an icon font                                              |
| `base_url`        | none          | The server that requests to a path go to                                    |
| `imports`         | none          | Other packages and files that your app imports                              |
| `bundle`          | none          | Makes an app to open from Finder, see below                                 |

{#files-and-server}

### Files and the Server

A site gets its files, its font and its data from where the page came from. A window comes from nowhere, so tell it:

```zig build in:mac-build
_ = @import("vapor").addMacApp(b, .{
    .name = "my_app",
    .root_source_file = b.path("src/main.zig"),
    .config = b.path("src/config.zig"),
    .theme = b.path("src/Theme.zig"),
    .optimize = optimize,

    // Found under the same path as on the site, such as /assets/logo.svg
    .files = &.{ "assets/fonts", "assets/logo.svg" },
    // The font of the body in template.html
    .font_family = "Barlow, sans-serif",
    // Vapor.fetch("/api/users", ...) asks https://example.com/api/users
    .base_url = "https://example.com",
});
```

Put the fonts of `Vapor.setFonts` in `files`. For an icon font that comes with a stylesheet, give the stylesheet as `icon_css` and the font itself in `fonts`:

```zig build in:mac-options
.icon_css = b.path("assets/css/bootstrap-icons.css"),
.fonts = &.{b.path("assets/css/fonts/bootstrap-icons.woff2")},
```

A server that checks the `Origin` of a request sees `base_url` there.

{#other-packages}

### Other Packages

The packages of your site are built for the browser. The Mac app needs its own, so list what your app imports:

```zig build in:mac-imports
.imports = &.{
    // A package in build.zig.zon. It gets your vapor, theme and config
    .{ .name = "opaque-ui", .from = .{ .package = "opaque_ui" } },
    // A file of yours, which can import those three too
    .{ .name = "components", .from = .{ .file = b.path("src/components.zig") } },
    // Any other module, used as it is
    .{ .name = "build_options", .from = .{ .module = build_options.createModule() } },
},
```

`name` is what you write in `@import`.

{#making-the-app}

## Making the App

Up to now it is a program you start from a terminal. To get an app for Finder and the Dock, say what it is:

```zig build in:mac-options
.title = "My App",
.bundle = .{
    // Yours alone, and never change it: macOS keeps the app's settings under it
    .id = "com.example.my-app",
    .version = "1.2.0",
    // Square, 1024 pixels or more, with the margin and round corners Mac icons have
    .icon = b.path("macos/icon.png"),
},
```

Then make a release:

%metal vapor release --mac

The app is `zig-out/macos/My App.app`. It runs on the kind of Mac it was built on, with the same macOS or a newer one. What your app stored while you ran it with `metal vapor run --mac` is not in it: to macOS that is another program.

{#helpers}

### Helpers

An app can bring programs of its own, such as a server it starts. Name them in `bundle`:

```zig build in:mac-helpers
.helpers = &.{
    .{ .name = "my-server", .program = server.getEmittedBin() },
},
```

They are put in `Contents/Helpers` inside the app.

{#signing}

## Sharing It with Others

Other Macs warn about an app, or refuse to open it, unless a developer signed it and Apple approved it. Apple's approval ("notarizing") is an automatic check. It publishes nothing.

`metal vapor release --mac` does both, and makes `zig-out/macos/My App-1.2.0.zip` to share. You need a paid Apple Developer account, and have to set up two things on your Mac, once:

1. **A certificate**, of the kind "Developer ID Application". In Xcode: Settings > Accounts > Manage Certificates > **+**. Only the account holder can make one.
2. **A login for Apple's check.** Make an app-specific password at account.apple.com, then run this. The password stays in your keychain, Metal never sees it:

%xcrun notarytool store-credentials metal --team-id TEAM123456 --apple-id you@example.com

If one is missing, Metal still builds the app, for your own Mac, and says what to do. To leave both out:

%metal vapor release --mac --no-sign

If you saved the login under another name than `metal`, or your Mac has more than one certificate, say so in `metal.zon`:

```zon
.{
    .mac = .{
        .notary_profile = "my-login",
        .certificate = "Developer ID Application: Jane Doe (TEAM123456)",
    },
}
```

### Without Metal

This builds and signs the app:

%zig build macos --release=safe "-Dmac-sign=Developer ID Application: Jane Doe (TEAM123456)"

Send it to Apple with `xcrun notarytool submit`, and attach the answer with `xcrun stapler staple`.

{#what-works}

## What Works

- **Elements:** boxes, rows and stacks, text and headings, icons, buttons, links and routes, SVG (`Svg` and `Graphic`), text fields and `TextArea` with `.bind`, forms, and `Anchor`.
- **Styles:** sizes, responsive styles, text styles, borders, shadows, hover, `.layer` patterns and gradients, transforms that move, scale or turn, transitions, animations and themes.
- **The rest:** `fetch` with cookies, timers, `Vapor.store` and `Vapor.load`, the clipboard, `onMount` and `onDestroy`, and the focus, sizes, scrolling, cursor and text of an `Element`.

Some things are a little different from a browser:

- An element with an `.animationExit` leaves the page at once, and what was around it closes up. A picture of it plays the animation. In a browser it keeps its place until the animation ends.
- With Reduce motion on in System Settings, colours still fade, but nothing slides, grows or scales.
- `Vapor.redirect` to a path starts the app over at that page. Only what `Vapor.store` kept is still there.
- A `TextField` tells your app only of Enter, Escape, Tab, Backspace and the up and down arrows. A `TextArea` tells it of every key.

{#not-yet}

## What Does Not Work Yet

- **Elements:** images, `Html`, tables, video and canvas.
- **Styles:** anything written as CSS (`.inlineStyle`, and rules for a `.class`), text shadows, blur, `rotateX` and `rotateY`. An SVG is drawn still. Write a see-through colour in it as `rgba(...)`, not as `#rrggbbaa`.
- **Browser features:** `document.cookie`, global listeners, `Element.listen`, dragging, `Event.formData`, and JavaScript functions of your own.

Vapor logs an element or an inline style it cannot show, once. The others do nothing, without a message.

Forms work, but without `Event.formData` you get their values from variables you `.bind`. [Vaporize](/docs/vapor/concepts/vaporize) forms need `Event.formData`, so they cannot be submitted in a Mac app yet.
