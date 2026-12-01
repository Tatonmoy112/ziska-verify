# Full-length screenshots of every page

Every page and state of the app, each from its top to its last line, at 1170 px wide (3x), in English, from the UI tests' fake backend.

```sh
FULL_SHOTS_DIR=D:/Project/ziska-verify-screenshots/<date> \
  flutter test test/ui/ --exclude-tags golden
FULL_SHOTS_DIR=D:/Project/ziska-verify-screenshots/<date> \
  flutter test tool/screenshots/
```

- **How it works:** `fullShot` in `test/ui/ui_helpers.dart`. A UI test's `shot('screen_…')` also saves the page when `FULL_SHOTS_DIR` is set; without it, nothing changes.
- **Length:** the view grows until no list you can touch on the top screen has anything left to scroll, then is cut back to the shortest such height.
- **Frozen moment:** no time passes while it grows, so a loader stays a loader.
- **Overlays:** an open sheet, dialog or menu is taken as it is.
- **Pictures:** drawn from the app's layer at 3x.
- **What is saved:** only whole pages (`screen_…`, `scanner_…`, `serial_stack_…`, `page_…`). Components and the translation, large-font and small-phone variants are left out.
- **Folders:** each page goes into a folder by area (`fullShotFolder`).
- **`extra_pages_test.dart`:** takes the pages the screen tests have no shot of: Sign Up with no roles, the language sheets, the pickers, a report's detail, a session's checks, the page not available, and the offline banner.
- **The pictures are not kept in the repo.**
