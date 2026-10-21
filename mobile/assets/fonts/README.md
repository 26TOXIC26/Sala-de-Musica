# Fonts

The two fonts of the Figma design. Both are free (SIL Open Font License 1.1).
The license texts are in this folder, next to the fonts.

| Font | Files here | Where they come from |
| --- | --- | --- |
| Inter 4.1 | `Inter-Regular`, `Inter-Medium`, `Inter-SemiBold` | https://github.com/rsms/inter/releases/tag/v4.1 (folder `extras/ttf`) |
| Plus Jakarta Sans 2.7.1 | `PlusJakartaSans-SemiBold`, `PlusJakartaSans-SemiBoldItalic`, `PlusJakartaSans-Bold` | https://github.com/tokotype/PlusJakartaSans/releases/tag/2.7.1 (folder `ttf`) |

Only these 6 files are here because the Figma text styles use only these weights
(see plan.md 4.3). `PlusJakartaSans-Bold` was added in mini phase 1.17: the Welcome
page of Figma writes its headline and the name *Music Room* in Bold, with raw text
values (no Figma text style). If the design gets another new weight, add its file
here and in `pubspec.yaml`.

The fonts are registered in `pubspec.yaml`. The text styles that use them are in
`lib/app/theme/app_text.dart`.
