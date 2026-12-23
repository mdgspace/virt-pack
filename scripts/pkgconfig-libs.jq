# Print the libraries that a build asked pkg-config for, one per line.
# Reads the events file of "bear intercept", in the format of Bear 3 or Bear 4.

# Options that take their value as a separate argument.
def takes_value:
    IN("--atleast-version", "--exact-version", "--max-version",
       "--atleast-pkgconfig-version", "--variable", "--define-variable",
       "--with-path", "--prefix-variable", "--maximum-traverse-depth", "--log-file");

(.started.execution? // .)
| select((.executable? // "") | test("(^|/)([^/]+-)?(pkg-config|pkgconf)$"))
| reduce .arguments[1:][] as $arg ({skip: false, names: []};
    if .skip then .skip = false
    elif ($arg | takes_value) then .skip = true
    elif ($arg | startswith("-")) then .
    else .names += [$arg] end)
| .names | join(" ")
| gsub("\\s*(!=|<=|>=|=|<|>)\\s*[^\\s,]+"; " ")
| splits("[\\s,]+")
| select(test("^[A-Za-z0-9][A-Za-z0-9+._-]*$"))
| select(. != "pkg-config" and . != "pkgconf")
