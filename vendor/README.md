# vendor/

Third-party deps vendored as git subtrees (squashed) and built from source via
`build.zig`. Vulkan is a system dependency, not vendored.

# vendor/sdl
- upstream `https://github.com/libsdl-org/SDL.git`
- tag `release-3.4.12`

# vendor/harfbuzz
- upstream `https://github.com/harfbuzz/harfbuzz.git`
- tag `14.1.0`

# vendor/freetype
- upstream `https://gitlab.freedesktop.org/freetype/freetype.git`
- tag `VER-2-14-3`

# vendor/zlib
- upstream `https://github.com/madler/zlib.git`
- tag `v1.3.2`

# vendor/libpng
- upstream `https://github.com/pnggroup/libpng.git`
- tag `v1.6.57`

## allyourcodebase packaging repos

Zig `build.zig` packaging for the upstream sources above. Their `.zon` files are
rewired to `.path` deps pointing at our vendored sources, so builds are offline.

# vendor/aycb/zlib
- upstream `https://github.com/allyourcodebase/zlib.git`
- tag `1.3.2`

# vendor/aycb/libpng
- upstream `https://github.com/allyourcodebase/libpng.git`
- ref `main`

# vendor/aycb/freetype
- upstream `https://github.com/allyourcodebase/freetype.git`
- ref `main`

# vendor/aycb/harfbuzz
- upstream `https://github.com/allyourcodebase/harfbuzz.git`
- ref `main`

## Remotes (local only, for `subtree pull`)

```bash
git remote add aycb-zlib     https://github.com/allyourcodebase/zlib.git
git remote add aycb-libpng   https://github.com/allyourcodebase/libpng.git
git remote add aycb-freetype https://github.com/allyourcodebase/freetype.git
git remote add aycb-harfbuzz https://github.com/allyourcodebase/harfbuzz.git
```

Add or update (always keep `--squash`):

```bash
git subtree add  --prefix=vendor/<name> <url> <tag> --squash
git subtree pull --prefix=vendor/<name> <url> <tag> --squash
```
