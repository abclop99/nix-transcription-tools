{
  description = "Video subtitle transcription tools using Whisper (CTranslate2)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        config = {
          allowUnfree = true;
          cudaSupport = true;
        };
        overlays = [
          (final: prev: {
            opencv4 = prev.opencv4.override { enableCuda = false; };
          })
        ];
      };

      transcribe = pkgs.writeShellScriptBin "transcribe" ''
        set -euo pipefail

        usage() {
          echo "Usage: transcribe [options] <file1.mp4> [file2.mp4 ...]"
          echo ""
          echo "Transcribe video/audio files to SRT subtitles using Whisper."
          echo ""
          echo "Options:"
          echo "  --force           Overwrite existing .srt files"
          echo "  --model MODEL     Whisper model (default: medium)"
          echo "  --language LANG   Language code (default: en)"
          echo "  --task TASK       Task: transcribe or translate (default: transcribe)"
          echo "  --help            Show this help"
          echo "  --                End of options"
          echo ""
          echo "Any other --flags are passed through to whisper-ctranslate2."
          exit 0
        }

        # Defaults
        FORCE=0
        MODEL="medium"
        LANGUAGE="en"
        TASK="transcribe"
        WHISPER_ARGS=()
        FILES=()

        # Parse arguments
        PARSING_OPTS=1
        while [ $# -gt 0 ]; do
          if [ "$PARSING_OPTS" -eq 1 ]; then
            case "$1" in
              --)
                PARSING_OPTS=0
                shift
                ;;
              --help)
                usage
                ;;
              --force)
                FORCE=1
                shift
                ;;
              --model)
                MODEL="$2"
                shift 2
                ;;
              --language)
                LANGUAGE="$2"
                shift 2
                ;;
              --task)
                TASK="$2"
                shift 2
                ;;
              --*)
                # Pass unknown flags through to whisper-ctranslate2
                if [ $# -ge 2 ] && [[ "$2" != --* ]] && [ -n "$2" ]; then
                  WHISPER_ARGS+=("$1" "$2")
                  shift 2
                else
                  WHISPER_ARGS+=("$1")
                  shift
                fi
                ;;
              *)
                FILES+=("$1")
                shift
                ;;
            esac
          else
            FILES+=("$1")
            shift
          fi
        done

        if [ ''${#FILES[@]} -eq 0 ]; then
          echo "Error: No input files specified."
          echo "Run 'transcribe --help' for usage."
          exit 1
        fi

        # Validate all files exist before starting
        MISSING=0
        for f in "''${FILES[@]}"; do
          if [ ! -f "$f" ]; then
            echo "Error: File not found: $f"
            MISSING=1
          fi
        done
        if [ "$MISSING" -eq 1 ]; then
          exit 1
        fi

        TOTAL=''${#FILES[@]}
        COMPLETED=0
        SKIPPED=0
        FAILED=0

        for i in "''${!FILES[@]}"; do
          INPUT="''${FILES[$i]}"
          IDX=$((i + 1))
          BASENAME="''${INPUT%.*}"
          SRT_FILE="''${BASENAME}.srt"

          echo "[''${IDX}/''${TOTAL}] Processing: $INPUT"

          # Check existing
          if [ -f "$SRT_FILE" ] && [ "$FORCE" -eq 0 ]; then
            echo "  Skipped (already exists: $SRT_FILE)"
            SKIPPED=$((SKIPPED + 1))
            continue
          fi

          # Extract audio
          TMPWAV="$(mktemp --suffix=.wav)"
          echo "  Extracting audio..."
          if ! ${pkgs.ffmpeg}/bin/ffmpeg -y -i "$INPUT" \
            -ar 16000 -ac 1 -c:a pcm_s16le \
            "$TMPWAV" 2>/dev/null; then
            echo "  ERROR: Failed to extract audio"
            rm -f "$TMPWAV"
            FAILED=$((FAILED + 1))
            continue
          fi

          # Transcribe
          echo "  Transcribing..."
          if ! ${pkgs.whisper-ctranslate2}/bin/whisper-ctranslate2 \
            "$TMPWAV" \
            --model "$MODEL" \
            --language "$LANGUAGE" \
            --task "$TASK" \
            --output_format srt \
            --output_dir "$(dirname "$INPUT")" \
            "''${WHISPER_ARGS[@]}"; then
            echo "  ERROR: Transcription failed"
            rm -f "$TMPWAV"
            FAILED=$((FAILED + 1))
            continue
          fi

          rm -f "$TMPWAV"

          # whisper-ctranslate2 names output based on input filename
          TMPWAV_BASENAME="$(basename "$TMPWAV" .wav)"
          WHISPER_OUTPUT="$(dirname "$INPUT")/''${TMPWAV_BASENAME}.srt"
          if [ -f "$WHISPER_OUTPUT" ] && [ "$WHISPER_OUTPUT" != "$SRT_FILE" ]; then
            mv "$WHISPER_OUTPUT" "$SRT_FILE"
          fi

          if [ -f "$SRT_FILE" ]; then
            echo "  Done → $SRT_FILE"
            COMPLETED=$((COMPLETED + 1))
          else
            echo "  ERROR: Output file not created"
            FAILED=$((FAILED + 1))
          fi
        done

        echo ""
        echo "Completed: ''${COMPLETED}/''${TOTAL} files (''${SKIPPED} skipped, ''${FAILED} failed)"
        [ "$FAILED" -eq 0 ]
      '';

    in {
      devShells.${system}.default = pkgs.mkShell {
        name = "transcription-tools";

        packages = [
          pkgs.whisper-ctranslate2
          pkgs.ffmpeg
          transcribe
        ];

        shellHook = ''
          echo "Transcription Tools Dev Shell"
          echo "  transcribe <files...>     - Transcribe video/audio to SRT"
          echo "  whisper-ctranslate2       - Whisper CLI (CTranslate2)"
          echo "  ffmpeg                    - Audio/video processing"
          echo ""
          echo "Run 'transcribe --help' for full usage."
        '';
      };

      packages.${system}.default = transcribe;
    };
}
