# vendor/

Third-party deps vendored as git subtrees (squashed) and built from source via
`build.zig`. Vulkan is a system dependency, not vendored.

# vendor/sdl
- upstream `https://github.com/libsdl-org/SDL.git`
- tag `release-3.4.12`

# vendor/harfbuzz
- upstream `https://github.com/harfbuzz/harfbuzz.git`
- tag `14.2.1`

# vendor/freetype
- upstream `https://gitlab.freedesktop.org/freetype/freetype.git`
- tag `VER-2-14-3`

# vendor/zlib
- upstream `https://github.com/madler/zlib.git`
- tag `v1.3.1`

# vendor/libpng
- upstream `https://github.com/pnggroup/libpng.git`
- tag `v1.6.58`

# vendor/bzip2
- upstream `https://gitlab.com/bzip2/bzip2.git`
- tag `bzip2-1.0.8`

# vendor/brotli
- upstream `https://github.com/google/brotli.git`
- tag `v1.1.0`

Add or update (always keep `--squash`):

```bash
git subtree add  --prefix=vendor/<name> <url> <tag> --squash
git subtree pull --prefix=vendor/<name> <url> <tag> --squash
```
