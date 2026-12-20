# Develop

```bash
cd triebwerk
flutter pub get
dart analyze
```

## Package tests

Run each package on its own:

```bash
(cd packages/triebwerk_narrative_session && dart test)
(cd packages/triebwerk_narrative_actors && flutter test)
(cd packages/triebwerk_world_map && flutter test)
(cd packages/triebwerk_traffic_sim && dart test)
(cd example && flutter test)
```

GitHub Actions runs each package as its own job on every push and pull request.

## Build this site

```bash
python3 tool/build_pages.py
python3 -m http.server --directory docs 8080
```

Open `http://localhost:8080`.

To include API docs locally:

```bash
python3 tool/build_pages.py --api
```

## GitHub Pages

The `Docs` workflow builds the guide and dartdoc, then deploys to GitHub Pages.

In the repository settings, set Pages source to **GitHub Actions**. After the workflow runs on `master`, the site is at:

`https://doppeltilde.github.io/triebwerk/`
