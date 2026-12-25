# Round 4 decisions

Decided on 2026-12-25. All five proposals accepted and applied to
`paper-theme` in `003fb27`.

| # | Proposal | Decision |
|---|---|---|
| 1 | Teal `#056872` → `#005770`, bright cyan `#006877` → `#005674` | ACCEPT |
| 2 | diff_add `#D8E5DF` → `#D9F0E5`, diff_delete `#EDDFD8` → `#EDD9CF` | ACCEPT |
| 3 | diff_text `#BCCAE4` → `#C6DAFF`, selection `#C9D9F5` → `#CBDBF6` | ACCEPT |
| 4 | Bright yellow `#8A5100` → `#775200` | ACCEPT |
| 5 | Turn the criteria into hard checks in `paper/check_palette.py` | ACCEPT |

After applying: `paper/verify.sh` passes for all six tools with no
warnings, and each of eight reverted colours fails the palette check.
