#!/usr/bin/env bash
# Enforces the import boundaries and folder rules from
# docs/flutter-architecture-guide.md (repo root).
# Usage: bash tool/check_boundaries.sh   (run from fitness_app/)

pkg=$(grep -m1 '^name:' pubspec.yaml | awk '{print $2}')
status=0

report() {
  if [ -n "$2" ]; then
    echo "❌ $1"
    echo "$2" | sed 's/^/   /'
    echo
    status=1
  fi
}

# 1. Features must not import other features
for dir in lib/features/*/; do
  [ -d "$dir" ] || continue
  name=$(basename "$dir")
  hits=$(grep -rn "import 'package:$pkg/features/" "$dir" 2>/dev/null \
    | grep -v "package:$pkg/features/$name/")
  report "features/$name imports another feature:" "$hits"
done

# 2. data/ must not import features/, services/, routes/, or Flutter UI
hits=$(grep -rnE "import 'package:($pkg/(features|services|routes)/|flutter/(material|widgets|cupertino)\.dart|material_ui/)" \
  lib/data 2>/dev/null)
report "data/ imports UI, features, services, or routes:" "$hits"

# 3. services/ must not import features/ or routes/
hits=$(grep -rnE "import 'package:$pkg/(features|routes)/" lib/services 2>/dev/null)
report "services/ imports features or routes:" "$hits"

# 4. shared/ must not import features/ or services/
hits=$(grep -rnE "import 'package:$pkg/(features|services)/" lib/shared 2>/dev/null)
report "shared/ imports features or services:" "$hits"

# 5. No relative imports into lib (keeps the checks above reliable)
hits=$(grep -rnE "import '\.\.?/" lib 2>/dev/null)
report "Relative imports found (use package: imports):" "$hits"

# 6. Depth: no folder more than 3 levels below lib/
hits=$(find lib -mindepth 4 -type d ! -path '*/.*' 2>/dev/null | sort)
report "Folders past the depth limit (max lib/<area>/<name>/<type>/):" "$hits"

# 7. No pass-through folders (a folder whose only content is one folder).
#    Area folders (features/, data/, shared/, services/) are exempt: an app
#    with one feature so far is fine.
hits=""
while IFS= read -r d; do
  entries=$(find "$d" -mindepth 1 -maxdepth 1 ! -name '.*')
  count=$(printf '%s\n' "$entries" | grep -c .)
  if [ "$count" -eq 1 ] && [ -d "$entries" ]; then
    hits="${hits}${d}/ only contains $(basename "$entries")/ (collapse it)"$'\n'
  fi
done < <(find lib -mindepth 2 -type d ! -path '*/.*' 2>/dev/null | sort)
report "Pass-through folders:" "${hits%$'\n'}"

# 8. Widget group folders need at least 2 hand-written files
hits=""
for d in lib/shared/widgets/*/; do
  [ -d "$d" ] || continue
  n=$(find "$d" -maxdepth 1 -name '*.dart' ! -name '*.g.dart' ! -name '*.freezed.dart' | grep -c .)
  if [ "$n" -lt 2 ]; then
    hits="${hits}${d%/}/ has $n file(s); move it back into shared/widgets/"$'\n'
  fi
done
report "Widget groups with fewer than 2 files:" "${hits%$'\n'}"

[ $status -eq 0 ] && echo "✅ Boundaries OK"
exit $status
