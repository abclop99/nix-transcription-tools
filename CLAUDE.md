# Transcription Tools

Nix flake providing video/audio-to-SRT subtitle transcription using `whisper-ctranslate2` (CTranslate2-based Whisper) with CUDA acceleration.

## Structure

- `flake.nix` — Single file flake with devShell, `transcribe` wrapper script, and package output

## Key Details

- Uses `whisper-ctranslate2` (nixpkgs package) — CLI-compatible with openai-whisper but ~4x faster
- CUDA support is hardcoded via `cudaSupport = true` in nixpkgs config
- CUDA binary cache (`cache.nixos-cuda.org`) must be configured at the system level (NixOS config); flake-level `nixConfig` doesn't work for untrusted users
  - Public key: `cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M=`
  - Build status: `hydra.nixos-cuda.org` (builds against `nixos-unstable-small`; `nixos-unstable` is a subset, so cache hits work for both)
- `transcribe` script handles multi-file batch processing with progress reporting
- Defaults: `--model medium --language en --output_format srt`

## Usage

```
nix develop          # Enter dev shell
transcribe *.mp4     # Batch transcribe
transcribe --help    # Show options
```
