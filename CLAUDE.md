@AGENTS.md

## Claude specific

- Read `AGENTS.md` before editing any file. It is the canonical instruction set.
- Use the file-scoped commands from `AGENTS.md` instead of full project runs.
- Do not add iOS, web, Firestore, Auth, or telemetry code. The target is Android only.
- Do not run `git config` or add commit trailers. The repository identity is already set.
- Keep local only files local. Do not force add anything listed in the `Local Only Files` section.
