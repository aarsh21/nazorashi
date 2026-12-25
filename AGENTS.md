# Nazorashi

The whole app is written in Blood. When Blood or its `ui` package seems unable to do something, look for a way in the app’s own Blood code first. If there is none, leave it out and say so. Don’t work around it with another language, toolkit or program.

Blood is new, so look it up instead of guessing: `blood guide`, `blood guide std` and `blood guide list`.

Don’t write code comments. Use clear names, and put explanations in Markdown.

Run `make check` and `make test` after a change. They also enforce the project’s rules, and each failure says what to do. Don’t loosen a rule to make it pass. When a rule changes, change its check. Write it down only if code can’t check it.

Read [DESIGN.md](DESIGN.md) before changing the window. Look at the running app afterwards, and say what you couldn’t check.
