# Prismedia for Umbrel · 4.0.0

Independent, noncommercial Linux amd64 and arm64 container build of [Prismedia](https://github.com/pauljoda/Prismedia/tree/b841cdcccba737cd757002adf88b3952847dc5ab) by Paul Davis. Not an official release or endorsed by the author. No media or credentials are bundled.

## Build and test

Run in a fresh checkout with Git, Bash, Python 3 and Docker Buildx on native Linux:

```sh
bash prepare.sh source
docker buildx build --load --provenance=false -f Dockerfile -t prismedia:local source
# On a disposable Linux runner (sudo to set ownership of the temporary data directory):
bash smoke.sh prismedia:local "$(dpkg --print-architecture)"
```

The workflow checks each native image with all capabilities dropped: Web UI, backend version, media tools, embedded PostgreSQL and a restart with persisted data. It assembles the versioned index from the tested platform digests only after both jobs pass. The Umbrel package independently tests installation and user flows. Prefer the pinned index over mutable tags.

## Runtime and changes

Adapted from [the upstream Dockerfile](https://github.com/pauljoda/Prismedia/blob/b841cdcccba737cd757002adf88b3952847dc5ab/infra/docker/unified.Dockerfile). The build uses pinned source and base revisions, native runners, a pinned audiowaveform source and verified Jellyfin FFmpeg packages. The upstream entrypoint is adapted by `prepare.sh` to run entirely as 1000:1000 instead of changing identities as root. The embedded PostgreSQL instance remains loopback-only. Do not share the container network namespace. System and optional Python dependency versions may vary between rebuilds.

Expose HTTP 8008 only behind a trusted proxy. Use an empty, persistent `/data` owned by 1000:1000, and a read-only `/media` mount. Create an administrator promptly on first launch. Stop the container before backing up all of `/data`, including hidden files. Media needs separate backups. Do not expose this service directly to the Internet.

## License and source

Prismedia © 2025 Paul Davis. Prismedia and these build adaptations are provided under [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/); **noncommercial use only**. See [LICENSE](LICENSE). Other components retain their own licenses. Sources include [BBC audiowaveform 1.10.3](https://github.com/bbc/audiowaveform/tree/cf17655089fb31b2b642b77d8c13c9960674eb4a), [Jellyfin FFmpeg](https://github.com/jellyfin/jellyfin-ffmpeg), [PostgreSQL](https://www.postgresql.org/), [.NET](https://github.com/dotnet/runtime), and the upstream lockfiles. The image includes the Prismedia notice under `/usr/share/doc/prismedia`.
