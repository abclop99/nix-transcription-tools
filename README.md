# Transcription Tools

Nix flake for batch transcribing video/audio files to SRT subtitles using [whisper-ctranslate2](https://github.com/Softcatala/whisper-ctranslate2) with CUDA acceleration.

## Requirements

- Nix with flakes enabled
- NVIDIA GPU with CUDA support
- x86_64-linux

### CUDA Binary Cache (recommended)

Without the cache, CUDA packages like onnxruntime and magma take hours to build from source. Add the [NixOS CUDA cache](https://nixos-cuda.org/) to your system config:

```nix
nix.settings = {
  substituters = [ "https://cache.nixos-cuda.org" ];
  trusted-public-keys = [ "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M=" ];
};
```

This must be configured at the system level (NixOS config or `/etc/nix/nix.conf`); flake-level `nixConfig` doesn't work for untrusted users.

## Usage

### Run directly

```sh
nix run /path/to/this/flake -- lecture.mp4
nix run /path/to/this/flake -- --model large-v3 --language ja *.mp4
```

### Install to profile

```sh
nix profile install /path/to/this/flake
transcribe lecture.mp4
```

### Dev shell

```sh
nix develop
transcribe *.mp4
whisper-ctranslate2 --help   # direct access to whisper CLI
ffmpeg -i input.mp4 ...      # audio/video processing
```

## transcribe options

```
Usage: transcribe [options] <file1.mp4> [file2.mp4 ...]

Options:
  --force           Overwrite existing .srt files
  --model MODEL     Whisper model (default: medium)
  --language LANG   Language code (default: en)
  --task TASK       Task: transcribe or translate (default: transcribe)
  --help            Show this help
  --                End of options

Any other --flags are passed through to whisper-ctranslate2.
```

The script extracts audio with ffmpeg, transcribes with whisper-ctranslate2, and outputs an `.srt` file next to each input file. The output format is always SRT. Existing `.srt` files are skipped unless `--force` is used.

## License

[MIT](LICENSE)
