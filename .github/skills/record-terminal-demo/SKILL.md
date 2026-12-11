---
name: record-terminal-demo
description: Record, replay and convert terminal demos with asciinema and agg (cast to GIF). Use when asked to record, play back, trim or export a demo of the hashing/cracking scripts (01-md5 … 06-bcrypt) for the slides or README.
---

# Recording terminal demos with asciinema + agg

## Install (Linux, Homebrew)

```
brew install asciinema agg
asciinema --version   # 3.x expected (apt ships an older 2.x)
agg --version
```

## Record

```
asciinema rec demo.cast                      # interactive, Ctrl+D or `exit` to stop
asciinema rec -c "just crack" demo.cast      # record a single command
asciinema rec --idle-time-limit 1 demo.cast  # cap pauses at 1s
asciinema rec --overwrite demo.cast          # replace an existing file
```

Tips for this repo:
- Run from the demo directory (e.g. `cd 01-md5`) and use its `justfile`
  recipes or `*.sh` scripts so the recording is reproducible.
- hashcat is long-running for some demos (e.g. `05-pepper/crack-with-pepper.sh`,
  ~2 min): record in full, then shorten with `--idle-time-limit` or `--speed`
  at conversion time rather than cutting the take.
- Use a clean prompt and a terminal around 100x30 so the GIF stays readable.
- Never record real secrets; only the sample data in `passwords.txt`.

## Play back

```
asciinema play demo.cast
asciinema play -s 2 -i 1 demo.cast   # 2x speed, idle capped at 1s
```

Space pauses, `.` steps one frame while paused.

## Convert to GIF / video

```
agg demo.cast demo.gif
agg --speed 1.5 --theme monokai --font-size 16 --idle-time-limit 1 demo.cast demo.gif
ffmpeg -i demo.gif -movflags faststart -pix_fmt yuv420p demo.mp4   # optional MP4
```

GitHub does not render `.cast` files; embed the GIF instead
(`![demo](demo.gif)`). Keep GIFs small (shorter takes, `--idle-time-limit`),
and optimise with `gifsicle -O3 --lossy=80 demo.gif -o demo.gif` if needed.

## Share

`asciinema upload demo.cast` publishes an unlisted recording on asciinema.org.
Only do this when the user explicitly asks for it.

## Repo conventions

- Store recordings under the demo they illustrate (e.g. `01-md5/demo.cast`)
  or in `slides/rsc/` when used by the slides.
- Commit the GIF/MP4 only if it is referenced; `.cast` files are small text
  and fine to commit as the source of truth.
