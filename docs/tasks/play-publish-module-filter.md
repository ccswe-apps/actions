# android-play-publish: `modules` filter

`~/src/midworld-apps/app-manager-android` builds three application modules, `:variant:root`, `:variant:deviceowner` and `:variant:test`. They share one version and one upload key, and go to three Play packages (`com.ccswe.appmanager.root_20201007`, `com.ccswe.appmanager.deviceowner`, `com.ccswe.appmanager.test`) through one service account. `android-build-app.yml` `bundle-modules` already puts every module in one `release-aab` artifact as `<module>/<name>.aab` plus an optional `<module>/mapping.txt`, with `:` mapped to `/` (`.github/workflows/android-build-app.yml:206-239`). `android-play-publish` takes one `package-name` (`.github/actions/android-play-publish/action.yml:35-37`), and `plan()` publishes every module directory in the artifact to that package in one edit (`play_publish.py:40-66`, `95-126`). The only caller, `midworld-apps/smokinglog-android` (`.github/workflows/android-build-app.yml:55-78`, `bundle-modules: app wear` at `:25`), sends both of its modules to `com.ccswe.SmokingLog` and doesn't change.

Context: `~/src/midworld-apps/app-manager-android/docs/rewrite/research/build-test-release.md` § 2 and § "Candidate cross-repo tasks".

## Steps

1. `action.yml`: add an optional `modules` input after `wear-modules` (`:44-46`), described as "Space-separated Gradle modules to publish (default: every module in the artifact).", default `''`. Pass it as `MODULES` in the step `env:` (`:73-80`). The name matches `bundle-modules` and `wear-modules`, and like them it takes Gradle paths (`variant:root`, `:variant:root` and `variant/root` all work).
2. `play_publish.py`:
   - `plan()` (`:40-66`) takes the list. After `by_module` is built and the root-AAB check (`:49-50`), map each entry through `module_dir()` (`:36-37`). If any is missing from `by_module` (no AAB, or not in the artifact), fail with `Module(s) not in the artifact: <names>`. Otherwise keep only those keys. Empty keeps everything.
   - The wear check (`:51-54`) then runs against the filtered set, so a wear module that was filtered out fails.
   - `main()` (`:142`) reads `MODULES`. Add it to the docstring's Env list (`:10-11`).
   - `publish()` needs no change: it uploads AABs and mappings only for the modules it's given.
3. `action.yml` header (`:8-26`): add `modules` to the example and a short matrix example (below). Say that each package needs its own call, and that a version code the package already has fails the edit, so legs must be independent.
4. `README.md:99`: mention the `modules` filter for several packages from one artifact. Also update the `fixture-android-play` line (`:122`).
5. Tests: the repo has no Python unit tests. Extend `fixture-android-play` (`.github/workflows/test.yml:649-683`). Add a `variant/root/` module with an AAB and mapping to the tree, and assert that:
   - `WEAR_MODULES= MODULES=':variant:root' dry_run` prints only `variant/root: variant/root/<aab>, variant/root/mapping.txt -> internal`, with no `app:` or `wear:` lines (the job-level `WEAR_MODULES=':wear'` would fail the wear check on the filtered set);
   - `WEAR_MODULES= MODULES='variant/root' dry_run` gives the same result;
   - `MODULES='app wear'` under the job's `WEAR_MODULES` passes, printing `wear: ... -> wear:internal` and no `variant/root` line;
   - `MODULES='variant/missing'` fails;
   - `MODULES='app'` with `WEAR_MODULES=':wear'` fails;
   - the existing assertions (no `MODULES`) still pass, with the extra module now in the output. Update their expected lines.
   Keep the two-AAB case last.
6. Lint: `actionlint -ignore 'specifying action "\$/[^"]*" in invalid format because ref is missing' -ignore 'reusable workflow call "\$/[^"]*" at "uses" is not following the format'` (`test.yml:43-45`).
7. PR, merge (no `[skip ci]`), then `gh workflow run release.yml -f bump=minor`. A new optional input is minor (`.github/workflows/release-tag.yml:37-42`, README "Releases").

## Caller shape

```yaml
  play:
    needs: pipeline
    if: needs.pipeline.outputs.release == 'true'
    runs-on: ubuntu-latest
    permissions:
      contents: read
      id-token: write
    strategy:
      fail-fast: false
      matrix:
        include:
          - { module: 'variant:root', package: com.ccswe.appmanager.root_20201007 }
          - { module: 'variant:deviceowner', package: com.ccswe.appmanager.deviceowner }
          - { module: 'variant:test', package: com.ccswe.appmanager.test }
    steps:
      - uses: actions/checkout@v7
        with:
          sparse-checkout: version.properties
          sparse-checkout-cone-mode: false
      # Optional `updatePriority=` in version.properties: the releases' in-app update priority (0-5; absent is 0).
      - id: version
        run: echo "update-priority=$(sed -n 's/^updatePriority=//p' version.properties | tr -d '[:space:]')" >> "$GITHUB_OUTPUT"
      - uses: ccswe-apps/actions/.github/actions/android-play-publish@v1
        with:
          workload-identity-provider: ${{ vars.PLAY_WIF_PROVIDER }}
          service-account: ${{ vars.PLAY_SERVICE_ACCOUNT }}
          package-name: ${{ matrix.package }}
          modules: ${{ matrix.module }}
          in-app-update-priority: ${{ steps.version.outputs.update-priority }}
```

The checkout and `version` steps are Smoking Log's (`.github/workflows/android-build-app.yml:63-78`); without `in-app-update-priority` every release gets priority 0 (`action.yml:50-52`). Each leg reads the same file, so all three packages get the same priority.

With `fail-fast: false`, "Re-run failed jobs" retries only the packages that failed. Re-uploading a version code a package already has would fail its edit.

## Verification

- `fixture-android-play` passes on the PR.
- Throwaway check: on a tree laid out like the App Manager artifact, `--dry-run` once per matrix leg shows exactly one AAB each.
- smokinglog-android's next release publishes as before (`app` to `internal`, `wear` to `wear:internal`).
