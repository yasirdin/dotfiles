# Merge settings.partial.json (second input) into settings.json (first input).
# Preserves existing hook execution order when the partial defines hooks; leaves
# user hooks untouched when the partial defines none.
def dedup: reduce .[] as $x ([]; if index($x) then . else . + [$x] end);

(.[0].hooks // {}) as $a
| (.[1].hooks // {}) as $b
| (.[0] * .[1])
| if $b == {} then .
  else .hooks = (($a + $b) | with_entries(
      .key as $k
      | if (($a[$k] // []) | type) == "array" and (($b[$k] // []) | type) == "array" then
          .value = ((($a[$k] // []) + ($b[$k] // [])) | dedup)
        else . end
    ))
  end
