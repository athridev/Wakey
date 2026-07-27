# Contributing to Wakey

Thanks for helping make Wakey better.

## Before opening a pull request

1. Keep changes focused and explain the user-facing reason.
2. Preserve Wakey's privacy model: no analytics, accounts, or unnecessary
   permissions.
3. Avoid synthetic input. Keep-awake behavior belongs in `WakeController`.
4. Build and run the release package:

   ```bash
   ./package.sh
   dist/Wakey.app/Contents/MacOS/Wakey --self-test
   codesign --verify --deep --strict dist/Wakey.app
   ```

5. Visually check both the on and off states on macOS.

## Style

- Prefer small, readable native Swift over new dependencies.
- Keep UI copy concise.
- Treat power assertions as scoped resources that must always be released.

By contributing, you agree that your contribution is licensed under the MIT
License.
