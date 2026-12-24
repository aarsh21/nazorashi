# FitGirl UI fixture

Launch Nazorashi with a synthetic FitGirl catalog and a local seeded torrent:

```sh
make fitgirl-fixture
sh tests/fitgirl-fixture/run.sh
```

In the app:
1. Search for `Summit` and open the result.
2. Start the download. Keep `setup.exe`, `data.bin` and `fg-01.bin`; untick `fg-optional-extra.bin`.
3. Pause, resume, and finish the download.
4. Run the Wine setup and choose the installed game.

Restart against the same HOME, library, downloads and prefixes:

```sh
sh tests/fitgirl-fixture/run.sh
```

For a fresh empty root, reuse its path:

```sh
root=$(mktemp -d)
FITGIRL_ROOT=$root make fitgirl-fixture
FITGIRL_ROOT=$root sh tests/fitgirl-fixture/run.sh
```

Check results:

```sh
sh tests/fitgirl-fixture/status.sh
```

`status.sh` compares downloads with the seed and shows progress, library entries, Wine setup files, served requests and blocked requests. Pass `$root` for a custom root. The fake `curl` serves only `Summit` and its images; other URLs are blocked. Only `magnet:?xt=urn:btih:0123456789abcdef0123456789abcdef01234567` is accepted.
