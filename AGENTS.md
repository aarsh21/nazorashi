# Nazorashi

## Code

Do not write code comments. This includes inline comments, block comments, documentation comments, and commented-out code. Use clear names and small functions. Keep explanations in Markdown.

Write all launcher code in Blood. Use the project toolchain and run the relevant Blood tests after changes.

## Design

Read [DESIGN.md](DESIGN.md) before changing the interface. It adapts Open Factor’s design rules to a Linux desktop launcher. Keep Nazorashi’s own palette, artwork, typography and identity. Do not import Open Factor’s colors, theme tokens or assets.

- Put content directly on the page. Group it with type and space. Avoid cards, decorative outlines and stacked fills.
- Lead with one game name or figure and one primary action. Give secondary actions less emphasis and hide actions that cannot work.
- Use plain sentence case. Avoid tips under headings, slogans and invented data.
- Keep frequent interactions immediate. Respect reduced motion and visible keyboard focus.
- Verify the running app in both themes, with empty and populated libraries, narrow and wide windows, enlarged text and keyboard navigation. Report any gaps in verification.
- Update [DESIGN.md](DESIGN.md) when the design rules change.
