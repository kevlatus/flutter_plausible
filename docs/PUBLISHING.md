# Publishing to pub.dev

This project uses an automated publishing flow via GitHub Actions.

## Intention

The goal is to ensure that every release published to [pub.dev](https://pub.dev/packages/flutter_plausible) is verified by our test suite and follows the official security recommendations using OpenID Connect (OIDC).

## Environment

Measurements show that `ubuntu-latest` is the most efficient runner for Flutter/Dart on GitHub Actions. It is pre-warmed for instant startup and includes the necessary system libraries for the Flutter toolchain.

## Workflow

1.  **Automated Testing**: On every push and pull request, the CI suite runs:
    *   Static analysis (lints)
    *   Unit and widget tests
    *   **Optimization**: We use `dart-lang/setup-dart` with `cache: true` to cache the Flutter SDK and dependencies, making the pipeline feel snappy and lightweight.
2.  **Release Process**:
    *   Update the version in `pubspec.yaml`.
    *   Update `CHANGELOG.md`.
    *   Create a git tag following the format `vX.Y.Z` (e.g., `v0.0.1`).
    *   Push the tag to GitHub.
3.  **CI/CD Publishing**:
    *   When a tag is pushed, the `publish` job is triggered.
    *   It uses the official `dart-lang/setup-dart` reusable workflow.
    *   Authentication is handled via OIDC (`id-token: write`), removing the need for long-lived secrets.

## Security

By using OIDC, we don't store any `PUB_CREDENTIALS_JSON` secret in the repository. The GitHub Actions runner dynamically requests a token from pub.dev to authorize the publication.
