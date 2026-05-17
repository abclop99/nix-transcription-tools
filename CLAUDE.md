# Transcription Tools

Nix flake providing video/audio-to-SRT subtitle transcription using `whisper-ctranslate2` (CTranslate2-based Whisper) with CUDA acceleration.

## Structure

- `flake.nix` — Single file flake with devShell, `transcribe` wrapper script, and package output

## Key Details

- Uses `whisper-ctranslate2` (nixpkgs package) — CLI-compatible with openai-whisper but ~4x faster
- CUDA support is hardcoded via `cudaSupport = true` in nixpkgs config
- CUDA binary cache (`cuda-maintainers.cachix.org`) must be configured at the system level (NixOS config); flake-level `nixConfig` doesn't work for untrusted users
- `transcribe` script handles multi-file batch processing with progress reporting
- Defaults: `--model medium --language en --output_format srt`

## Usage

```
nix develop          # Enter dev shell
transcribe *.mp4     # Batch transcribe
transcribe --help    # Show options
```
