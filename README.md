# Label

Local annotation workspace for CVAT and Label Studio.

This repository stores the custom operational layer and annotation documentation for the local setup, not the full upstream source trees.

## Layout

- `CVAT/`
  - resident startup and verification scripts
  - pilot dataset manifests
  - Codex annotation documentation in Chinese
- `Label-Studio/`
  - local startup script

## Notes

- Upstream CVAT source is tracked separately from this repository.
- Label Studio runtime data and Python virtualenv are intentionally excluded.
- The annotation workflow uses Chinese labels inside CVAT and maps them to English labels during export.
