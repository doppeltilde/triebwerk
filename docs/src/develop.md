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
(cd packages/triebwerk_npc_sheet && flutter test)
(cd packages/triebwerk_flora && flutter test)
(cd packages/triebwerk_aquatic && flutter test)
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

## Version

All packages share the version in [`VERSION`](https://github.com/doppeltilde/triebwerk/blob/master/VERSION).

```bash
python3 tool/sync_version.py
python3 tool/sync_version.py --check
```

## Publish

pub.dev automated publishing can update packages that already exist. The first `0.0.1` upload of each package still has to be done once with `dart pub publish`. After that, enable **GitHub Actions** publishing on each package admin page:

- Repository: `doppeltilde/triebwerk`
- Tag pattern: `v{{version}}`
- Enable publishing from push events: on
- Enable publishing from workflow_dispatch events: off
- Require GitHub Actions environment: off

Publishing runs only when a matching version tag is pushed.

Keep every package on the same version, then publish by pushing a matching tag:

```bash
python3 tool/sync_version.py
git tag v0.0.2
git push origin v0.0.2
```

The `Publish to pub.dev` workflow publishes the modules first, then the umbrella package.

Local dry-run:

```bash
python3 tool/publish.py --dry-run
```

## GitHub Pages

The `Docs` workflow builds the guide and dartdoc, then deploys to GitHub Pages.

In the repository settings, set Pages source to **GitHub Actions**. After the workflow runs on `master`, the site is at:

`https://doppeltilde.github.io/triebwerk/`
