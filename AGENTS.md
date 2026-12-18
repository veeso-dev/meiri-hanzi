# Meiri Hanzi development

Read the [implementation spec](docs/spec.md) and [README](README.md) first.
The spec distinguishes the starter build from the approved release scope.
Follow the [implementation order](docs/spec.md#implementation-order) for
dependencies and use the [open issues][issues] for current progress.
Start with [the lesson format][first] for the data work.

- Match the issue to its spec section and check existing behavior first.
- Use the shared schedule and lesson view for all entry points.
- Regenerate the project with `just project` after target or file changes.
- Run `just strokes` after lesson edits. Review the effect on past dates.
- Run `just build_site` after site edits and commit the compiled CSS.
- Use `just fmt` and `just check` before handoff.
- Keep generated stroke data with its notices and Arphic license.
- Keep session logs and review artifacts outside the checkout.
- Keep the spec and README in sync with shipped behavior. Record remaining
  device checks or dependencies at handoff.

[issues]: https://github.com/veeso-dev/meiri-hanzi/issues
[first]: https://github.com/veeso-dev/meiri-hanzi/issues/7
