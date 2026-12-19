# Known follow-ups

## Remote photos are still on `Image.network`

The screens that draw a picture from the server (catalogue stills, session
heroes, the coach's photo, the meal check-in) still use `Image.network`, so a
second look at the same picture fetches it again. `cached_network_image` is
already a dependency and is what we want them on.

The swap was tried and backed out. The capture harnesses feed the renderer by
answering the image loader's HTTP requests (`debugNetworkImageHttpClientProvider`),
and the cached widget reads through its own cache manager instead, so every
capture came out with the picture missing. A cache manager for the harnesses was
written, but the widget kept drawing its placeholder even when the manager
answered with real bytes, and no capture could be taken to prove the change
looked the same.

Before this goes in, the capture path needs to be able to seed that cache and
show the picture; then the swap is a small change and the before/after captures
are the proof.
