# lucide_icons_flutter (local subset)

Flick uses only the default `Lucide` font family and unweighted icon fields from
`lucide_icons_flutter` 3.1.14+2. The upstream package also declares five
weighted font families (`Lucide100` through `Lucide600`) and bundles all six
font files in every app that depends on it.

This local path package keeps the upstream package name, license, `Lucide`
font, and all 3,912 default-family `IconData` fields (including `...Dir`
variants), so imports and icon codepoints stay unchanged. The unused weighted
font families and fields are omitted to avoid shipping about 2.5 MiB of fonts
inside the APK.

Upstream: <https://github.com/vqh2602/lucide-flutter-main> (MIT, see `LICENSE`).
