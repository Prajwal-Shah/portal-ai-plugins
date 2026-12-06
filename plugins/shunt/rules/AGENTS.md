# Shunt (IDE Rule)

Keep the main context window small by offloading bulk reads and boilerplate generation:

1. **Large reads (`> 350` lines or `3+` files):** Use `/bulk-reader` (`scripts/bulk-read` via Portal AiKA, or a lightweight read-only subagent on hosts without Portal) instead of reading entire files into the main thread.
2. **Targeted edits and debugging:** Use targeted line ranges (`offset`/`limit` or `StartLine`/`EndLine`) when you need exact lines.
3. **Boilerplate generation (`> 80%` predictable from a reference file):** Use `/code-writer`, then review and apply surgical edits.
4. **Never delegate secrets:** Never pass `.env`, `*.pem`, `*.key`, or credential files to `shunt` scripts.
