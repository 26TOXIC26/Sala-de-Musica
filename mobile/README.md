# The app

The Flutter app of Sala de Musica, for Android, iOS and the web. How to run it, with the backend that it needs, is in the
[main README](../README.md#quick-start).

Some core files of the app hold only a notice, because of the rules of 42 / 1337, so the app does not start from this
repository. The list is in the main README, under [What is withheld](../README.md#what-is-withheld).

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
