# Story cards

Edit data/story/cards.json and build the ROM. Each key under sequences names
an ordered list. To show a sequence named Interlude from a field event, fade
to black and call JSL Cards_Interlude with 8-bit A/X/Y and the field font
resident. Playback restores the field and fades it in. Keep the event trigger
in the story code so loading a save can bypass it.

Each card requires text. Add heading for a muted line above it. Text wraps
automatically. Use a JSON newline to force a break. Width counts characters,
spacing counts tile rows between lines. Hold, fade (each direction), and
pause (black after the card) use seconds at 60 Hz. Fades round to 16 equal
brightness steps. Omit hold for a reading time based on word count.
Card values override defaults. For example, add this entry under sequences.

    "Interlude": [
      {"heading": "At dusk", "text": "The last lantern went out."},
      {"text": "Then the bell rang.", "hold": 4, "pause": 1}
    ]

The compiler checks line lengths, vertical fit, font support and timer ranges.
Generated cards.inc is a build artifact.
