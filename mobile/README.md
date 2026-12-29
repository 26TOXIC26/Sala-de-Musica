# The app

The Flutter app of Sala de Musica, for Android, iOS and the web. How to run it, with the backend that it needs, is in the
[main README](../README.md#quick-start).

| Folder | What is inside |
|---|---|
| `lib/app` | The theme and the router |
| `lib/core` | The API client, the sockets, the audio, the offline mode, the location |
| `lib/data` | The models, the repositories and the providers |
| `lib/features` | One folder per page |
| `lib/shared` | The widgets that several pages use |
| `test` | The tests, in the same folders |

```sh
make mobile-deps      # from the root of the repository
make mobile-run       # in Chrome
make mobile-test
```
