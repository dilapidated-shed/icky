# ICKY

From the parser archive extract icky-native.tar.gz and confirm SHA-256 `f95d024a55a84788bdbdd6b2b9bb131ea6e7d715a96afd14f0fb60fd270e78e8`. Extract its runtime, app, provenance and launch.grease. With [the Grease native build](https://github.com/dilapidated-shed/grease/actions/runs/51268028162/artifacts/17634903158) under its ysh name, use `python3 check_roles.py /absolute/path/to/extracted/root /absolute/path/to/ysh`. The 30 results report token roles and exit status. The test also checks the v3 source frame and leaf byte slices. It makes no assumptions about mathematical values in a C consumer.

[Source revisions, archive checksums and download links](artifacts.tsv) identify the December 28, 2026 host inputs. GitHub may expire the archives.
