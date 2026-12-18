# Meiri Hanzi development

Read [the implementation spec](docs/spec.md) and [README](README.md) first.
Use the shared schedule and lesson view for all entry points.

- Regenerate the project with `just project` after target or file changes.
- Run `just strokes` after lesson edits. Review the effect on past dates.
- Run `just build_site` after site edits and commit the compiled CSS.
- Use `just fmt` and `just check` before handoff.
- Keep generated stroke data with its notices and Arphic license.
- Keep session logs and review artifacts outside the checkout.
