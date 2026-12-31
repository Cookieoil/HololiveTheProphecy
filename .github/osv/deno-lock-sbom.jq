# Converts a deno.lock's installed esm.sh dependency set into the CycloneDX SBOM osv-scanner
# reads. Shared by validate_game_data.yml (pull request gate) and dependency_audit.yml (weekly
# sweep) so the two scans cannot drift apart.
#
# Only `.remote` is read - it is the installed, integrity-hashed set; `redirects` maps range
# specifiers (`@^1.2.3`) to resolved URLs, so a range would be reported as a version nobody
# installed. Any `.remote` URL outside esm.sh's /v<N>/ and /stable/ prefixes, and any non-empty
# `.npm` section, errors instead of being scanned minus the packages the filter dropped.
def esm:
  capture("^https?://esm\\.sh/(?:v[0-9]+/|stable/)?(?<name>@[^/@?]+/[^@/?]+|[^@/?]+)@(?<version>[0-9][^/?]*)");
( (.remote // {}) | keys ) as $keys
| ( $keys | map(. as $k | {key: $k, hit: ([$k | esm] | .[0])}) ) as $parsed
| ( $parsed | map(select(.hit == null)) | map(.key) ) as $unmatched
| if (($unmatched | length) > 0) or (((.npm // {}) | keys | length) > 0) then
    error("deno.lock entries this SBOM filter cannot read: \($unmatched | join(", ")); npm entries: \((.npm // {}) | keys | length)")
  else
    $parsed
    | map(.hit)
    | map({name: .name, version: .version})
    | unique_by(.name + "@" + .version)
    | map({type: "library", name: .name, version: .version,
           purl: ("pkg:npm/" + (if (.name | startswith("@")) then ((.name | split("/")) | ((.[0] | @uri) + "/" + .[1])) else .name end) + "@" + .version)})
    | {bomFormat: "CycloneDX", specVersion: "1.5", version: 1, components: .}
  end
