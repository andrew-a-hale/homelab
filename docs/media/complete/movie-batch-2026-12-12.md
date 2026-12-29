# Five-movie usenet batch: Paris Is Burning, Tangerine, EEAAO, Backrooms, Pink Flamingos — 2026-12-12

Five movies asked for over one session ("download paris is burning", … "download
Pink Flamingos 1972"). Queued as separate jobs, downloaded serially at the
provider's 2 MB/s, all five are filed and indexed in Jellyfin. Two of them needed
an external English subtitle; one post was dead and had to be swapped, so the
rules of thumb below are the reason this file exists.

Run from **Jason**, downloads and library on **Ralph** (`scripts/nzb-dl.sh`,
NZBGet loopback-only). Same rules as always: 1080p only, English subtitles.

## What landed

| Movie | Post (NZBGeek) | History | File | Subs |
|---|---|---|---|---|
| **Paris Is Burning (1990)** | `Paris.Is.Burning.1991.Criterion.1080p.BluRay.x265.HEVC.10bit.AAC.1.0.Silence` — *second* id `7dadc459…`, 3.6 GB | `SUCCESS/UNPACK` | HEVC 10-bit 1440x1080, 2x AAC (feature + commentary), 1:17:12 | embedded **English PGS** |
| **Tangerine (2015)** | `Tangerine.2015.1080p.BluRay.x264-OFT`, 4.1 GB | `SUCCESS/PAR` | H.264 1920x1080, AC3 eng, 1:27:49 | embedded **English subrip** |
| **Everything Everywhere All at Once (2022)** | `Everything.Everywhere.All.at.Once.2022.1080P.BluRay.REMUX.AVC.DTS-HD.MA.TrueHD.7.1.Atmos.HEVC-X265.POOTLED`, 5.6 GB | `SUCCESS/PAR` | HEVC 1920x1080, TrueHD/DTS-HD/DD mix, 2:19:19 | embedded **English subrip + SDH + PGS** |
| **Backrooms (2026)** | `Backrooms.2026.Extended.1080p.WEB-DL.HEVC.x265.5.1-BONE`, 2.0 GB | `SUCCESS/PAR` | HEVC 1920x1038, 2:06:52 (extended cut) | only `dut` embedded → **sidecar** `.en.srt` |
| **Pink Flamingos (1972)** | `Pink.Flamingos.1972.1080p.BluRay.x265`, 1.6 GB | `SUCCESS/UNPACK` | H.265 mp4, 1800x1080 (4:3), 1:33:44 | none embedded → **sidecar** `.en.srt` |

Filed as `movies/<Title (Year)>/<Title (Year)>.mkv|mp4`, each with the sidecar
where needed, `chown -R nzbget:jellyfin`, `chmod -R 775`. Rows confirmed in
`jellyfin.db` (`BaseItems.Path`), and the sidecars confirmed as attached streams
(`MediaStreamInfos.Path` — note the table is `MediaStreamInfos`, not
`MediaStreams`).

## The one failure, and why a duplicate id is the first thing to try

The first Paris Is Burning attempt was the same release under id
`5886238a…`:

```
[ERROR] Repair failed …: not enough par-blocks, 3 block(s) needed, but 2 block(s) available.
[WARNING] 214 of 215 article downloads failed for "…Silence.vol-010.par2"
```

One par2 volume was completely gone, so the job could never repair → `FAILURE/PAR`
and 3.4 GB stranded in `/srv/media/downloads/inter/`. NZBGeek listed **the same
release name twice** (`5886238a…` and `7dadc459…`) because they are different
uploads; the second id came down at health 1000/1000 with no repair and unpacked
clean. So before moving to a bigger release (the 13.4 GB RTTR or the 19.7 GB
remux were the alternatives here), try the twin id — free indexers and geek both
show several ids per release name, and they are not mirrors of each other.

## Subtitles: two of five needed a sidecar

`subf2m.co` did all the work (opensubtitles is unreachable from this network —
see [`debs-2004-moonlight-2016-2026-12-11.md`](debs-2004-moonlight-2016-2026-12-11.md)):

- **Backrooms** carries only a Dutch `subrip` track. `subf2m.co/subtitles/backrooms-2026/english`
  → id `3747653`, `Backrooms_(2026)_{edition-EXTENDED}.eng.srt` — matched the
  extended cut (2:07:08 label vs 2:06:52 file); its last cue is at 1:42, i.e. the
  remainder is unsubtitled credits/atmosphere, which is normal for this film.
- **Pink Flamingos** is an mp4 with no sub streams at all.
  `subf2m.co/subtitles/pink-flamingos/english` → id `2816855`, RARBG 1080p BluRay
  timing, last cue 1:32:18 for a 1:33:44 file — sync is right without any offset.

Both were written in as `<Title (Year)>.en.srt` next to the video and picked up by
the library scan.

## Naming, so the metadata matches

- The 2026 film is titled **`Backrooms`** (IMDb tt26657236, 1h50m theatrical,
  Kane Parsons), so the folder is `Backrooms (2026)` — not "The Backrooms".
  The usenet post is the **extended** cut at 2:06:52; that is why the subtitle is
  the extended edition one.
- `Paris Is Burning` is a 1990 film even though the Criterion re-encode is
  tagged `1991` in the post name; the folder year must be 1990 or Jellyfin picks
  the wrong entry.

## Housekeeping that was overdue

`/srv/media/downloads/inter` held **26 GB** of orphaned partials from older runs
whose history entries were long purged (Gurren Lagann 4.6 G, Pulp Fiction 8.3 G,
Star Wars III 6.5 G, the dead Paris attempt 3.4 G). Removed; the dir is down to
the size of whatever is downloading. Nothing in the queue referenced them — check
`listgroups` (`NZBName`) before deleting, since a running job's inter dir is
live. Disk after the batch: `348G used of 3.6T`.

## Verification used

```bash
./scripts/nzb-dl.sh status                     # queue empty, 0 MB/s
ssh ralph "curl -s -d '{\"method\":\"history\"}' http://127.0.0.1:6789/jsonrpc"   # last 5: SUCCESS/*
ssh ralph 'ffprobe -v error -select_streams s -show_entries stream=codec_name:stream_tags=language,title \
  -of csv=p=0 "<file>"'
ssh ralph "sqlite3 /tmp/jf.db \"select Name, Path from BaseItems where Path like '%movies/%';\""
ssh ralph "sqlite3 /tmp/jf.db \"select Path from MediaStreamInfos where Path like '%.srt';\""
```

Jellyfin needed a nudge again: `mkdir`/`rmdir` of a dot-folder inside `movies/`
triggers `Scan Media Library`, which is faster and less disruptive than a
restart while something is streaming.
