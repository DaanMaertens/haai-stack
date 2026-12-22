# Coding standards

What Julia code in this repo must look like. Hints follow these rules and /code-review checks against them.

## Julia

- **J1 Style:** JuliaFormatter with Blue style (`.JuliaFormatter.toml`) handles layout. Naming follows the
  Julia manual's style guide, including `!` on functions that mutate an argument.
- **J2 Trim-ready:** code stays compilable with `juliac --trim`: concrete struct field types (add a type
  parameter instead of `Any` or an abstract type), type-stable functions, concretely typed containers, no
  `eval`, `@eval`, runtime `include` or `invokelatest`.
- **J3 Argument types:** annotate only to dispatch, with the most abstract type that works
  (`AbstractString`, `AbstractVector{<:Integer}`). Never annotate for speed.
- **J4 Errors:** one small `<: Exception` type per kind of failure, raised with `throw`. Return `nothing`
  only when absence is a normal outcome. Only the CLI entry point catches, and it maps exceptions to an
  exit code and message.
- **J5 Globals:** module-level bindings are `const`. Shared mutable state lives in a `const` `Ref` or
  container.
- **J6 Docstrings:** Claude writes them during review. Public API (exported or `public`): signature line,
  arguments, return value, thrown exceptions and an example, written with the humanizer skill. Internal
  functions: one or two sentences.
- **J7 Tests:** `Test` stdlib, one `@testset` per behaviour. `test/runtests.jl` runs Aqua.jl's `test_all`
  and JET's `@test_opt` on the entry points, which enforces J2.

## Code and comments

- **Comments:** brief, only where naming isn't enough. They explain the how, not the why or earlier
  versions, unless asked.
- **Language:** identifiers, comments and messages in English.

## PR titles, commit subjects and task names

Task names become branch names.
- Say what changes, in plain words, in at most about 60 characters.
- Reasons, conditions and follow-ups go in the body.
- No jargon verbs and no repeated words.
- Example: "Block writes outside the worktree", not "Harden the guardrail hook's guarding of writes".

Commit bodies:
- Optional. At most 3 lines: why, not what the diff already shows.
- No dashes as connectors, no bold, no 'not X but Y' contrasts.
- No filler words: crucial, robust, ensure, enhance, key, seamless.
