# jovx_scanner

Every screen that reads a code with the camera, in either app, is this one: the card barcode at a
sale, a card activation, a prize QR, a member's code at the counter.

- `scanCode(context, ...)` opens the camera as a page and answers with the code, or null.
- `JovxScannerView` is the same camera inside a screen of the caller's own.

The package knows nothing about an app: the caller passes the title and the hint, and decides
whether a code is the one it wants (`accept`). Do not build another camera screen.
