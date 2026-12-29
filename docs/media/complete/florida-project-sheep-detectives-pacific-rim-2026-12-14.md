# The Florida Project, The Sheep Detectives, Pacific Rim (2013) — 2026-12-14

Three 1080p films requested in one session, all picked with NZBGeek and queued
into NZBGet on Ralph as `Movies` (job ids 9, 10, 11).

## What was picked and why

| Title | Post | Size | Health | Job |
|---|---|---|---|---|
| The Florida Project (2017) | `The.Florida.Project.2017.1080p.BluRay.x264-OFT` | 5.5 GB | 99.9% | 9 — `SUCCESS/PAR` |
| The Sheep Detectives (2026) | `The.Sheep.Detectives.2026.BluRay.1080p.DDP.5.1.Atmos.x264-hallowed` | 9.6 GB | 100% | 10 — `SUCCESS/PAR` |
| Pacific Rim (2013) | `Pacific.Rim.2013.1080p.BluRay.DDP.5.1.H.265-iVy` | 5.9 GB | 99.9% | 11 — downloading |

- **OFT / hallowed / iVy over the bigger remuxes.** 2 MB/s is the NZBGet cap, so
  a 30 GB REMUX costs 4 h of the link for a film nobody will watch on a 4K set;
  all three chosen posts are 5–10 GB BluRay-sourced 1080p with a full-bitrate
  audio track.
- **Only the first Pacific Rim.** `Pacific.Rim.Uprising` (2018) is a separate
  film and is not in the library, which is what was asked.
- Library had none of the three (checked `ls /srv/media/movies`), so no dupe
  risk from the `DupeMode` default.

## Subs: file, not post name

All three carry English subs embedded, so nothing was fetched from `subf2m.co`:

```
The Florida Project: subrip eng, subrip eng "English SDH"
The Sheep Detectives: subrip eng, hdmv_pgs eng, hdmv_pgs eng SDH (+ chi/jpn/dut/fre/ger/spa)
Pacific Rim:          checked on landing
```

## Filing

The job name (from the post's own subject) becomes the folder under `movies/`
and it is ugly — `…vol-01.par2_ yEnc  40432 (1-1)`. Filed by hand, per
`docs/media/README.md` (movies have no `SxxEyy`, so `nzb-tidy.sh` leaves them):

```bash
movies/The Florida Project (2017)/The Florida Project (2017).mkv
movies/The Sheep Detectives (2026)/The Sheep Detectives (2026).mkv
# chown -R nzbget:jellyfin, chmod -R 775
```

Years from TMDB: Florida Project 2017, The Sheep Detectives 2026.

## Decision: the Jellyfin proof had to include the WAL

Copying only `jellyfin.db` to `/tmp` answered with the *pre-move* paths for both
films — which looks exactly like "Jellyfin never rescanned", and cost a
needless service restart. Jellyfin runs SQLite in WAL mode and
`jellyfin.db-wal` is a live 3–4 MB; the `.db` alone reads from the last
checkpoint.

Fix, now in `docs/media/README.md` and the `usenet-download` skill:

```bash
ssh ralph 'sudo sh -c "cp /var/lib/jellyfin/data/jellyfin.db /var/lib/jellyfin/data/jellyfin.db-wal /var/lib/jellyfin/data/jellyfin.db-shm /tmp/ && chmod 644 /tmp/jellyfin.db*"'
ssh ralph "sqlite3 /tmp/jellyfin.db \"select Name, Path from BaseItems where Path like '%Florida%';\""
```

With the WAL the rows showed the correct new paths, i.e. the file watcher had
already done its job. `POST /jf/Library/Refresh` with the `ApiKeys.AccessToken`
answers 204 and is the manual trigger if a rescan is ever genuinely needed.

## Verified

```
BaseItems: The Florida Project | /mnt/storage/media/movies/The Florida Project (2017)/The Florida Project (2017).mkv
BaseItems: The Sheep Detectives | /mnt/storage/media/movies/The Sheep Detectives (2026)/The Sheep Detectives (2026).mkv
```

Both 4.9 GB and 8.6 GB on disk, owned `nzbget:jellyfin`, mode 775.
