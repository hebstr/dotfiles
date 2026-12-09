def bytes:
  [explode[] | if . < 128 then . else (range(0; if . < 2048 then 2 elif . < 65536 then 3 else 4 end) | 128) end];

def before_continuations($b; $i):
  if $i >= 2 and $b[$i - 1] == 10 and $b[$i - 2] == 92 then before_continuations($b; $i - 2) else $i end;

def glued($b):
  before_continuations($b; .Hash.Offset) as $i
  | $i > 0 and ($b[$i - 1] | IN(32, 9, 10, 59, 38, 124, 40) | not);

def dpart:
  if .Type == "Lit" then .Value | gsub("\\\\\n"; "") | gsub("\\\\(?<c>[$`\"\\\\])"; .c)
  elif .Type == "ParamExp" then "$" + (.Param.Value // "x")
  else "$x" end;

def part:
  if .Type == "Lit" or .Type == "SglQuoted" then .Value
  elif .Type == "DblQuoted" then [.Parts[]? | dpart] | add // ""
  elif .Type == "ParamExp" then "$" + (.Param.Value // "x")
  else "$x" end;

def render: [.Parts[]? | part] | add // "";

def opts: until(length == 0 or (.[0] | startswith("-") | not); .[1:]);

def strip:
  if length == 0 then .
  elif .[0] == "env" then
    (.[1:] | opts | until(length == 0 or (.[0] | test("^[A-Za-z_][A-Za-z0-9_]*=") | not); .[1:]) | strip)
  elif (.[0] | IN("sudo", "exec", "nohup", "nice", "stdbuf", "time")) then (.[1:] | opts | strip)
  elif .[0] == "timeout" then (.[1:] | opts | .[1:] | strip)
  else . end;

def leading_opts: .[1:] | .[: length - (opts | length)];

def symbolic_flags: leading_opts | any(.[]; test("^-[a-zA-Z]*s[a-zA-Z]*$") or . == "--symbolic");

def base: split("/") | last;

def install:
  . as $w
  | ($w[0] // "") as $p0
  | ($w[1] // "") as $p1
  | ($w[2] // "") as $p2
  | (($p0 | IN("apt", "apt-get", "systemctl")) and ($w | length) > 1)
    or $p0 == "stow"
    or ($p0 == "claude" and $p1 == "plugin" and $p2 == "install")
    or (($p0 | IN("pip", "pip3")) and $p1 == "install")
    or ($p0 == "uv" and (($p1 == "pip" and $p2 == "install") or (($p1 | IN("tool", "python")) and ($p2 | IN("install", "upgrade")))))
    or ($p0 == "cargo" and $p1 == "install")
    or ($p0 == "npm" and ($p1 | IN("install", "i")) and ($p2 | IN("-g", "--global")))
    or ($p0 == "snap" and ($p1 | IN("install", "refresh")))
    or ($p0 == "ln" and ($w | symbolic_flags))
    or ($p0 | base) == "sys-update";

def helper: base == "sudo-askpass" or . == "$SUDO_ASKPASS";

def shell_flags: leading_opts | map(select(test("^-[a-zA-Z]+$")) | ltrimstr("-")) | add // "";

def askpass:
  . as $w
  | ($w[0] // "") as $p0
  | if ($p0 | helper) then true
    elif ($p0 | base | IN("bash", "sh")) then
      ($w | shell_flags) as $f
      | ($f | contains("n") or contains("c") | not) and ((($w[1:] | opts)[0] // "") | helper)
    else false end;

def shell_code:
  . as $w
  | ($w[0] // "") as $p0
  | if ($p0 | base | IN("bash", "sh")) and (($w | shell_flags) | contains("c")) then ($w[1:] | opts)[0] // empty
    elif $p0 == "showboat" then
      ($w[1:] | if .[0] == "--workdir" then .[2:] else . end)
      | if .[0] == "exec" and (.[2] | IN("bash", "sh")) then .[3] // empty else empty end
    else empty end;

def hits:
  . as $w
  | ($w[0] // "") as $p0
  | ($p0 | ltrimstr("/snap/bin/")) as $q0
  | (if ($w | install) then "Tinstall" else empty end),
    (if ($w | askpass) then "Taskpass" else empty end),
    (if $p0 | IN("libreoffice", "soffice") then "Tdocx" else empty end),
    (if $q0 | IN("chromium", "chromium-browser", "firefox") then "Tchromium" else empty end),
    (if $p0 == "showboat" then "Tshowboat" else empty end),
    ($w | shell_code | "C" + .);

($c | bytes) as $b
| if any(.. | objects | select(has("Hash")) | (.Text // ""); test("\\\\\n$")) or any(.. | objects | select(has("Hash")); glued($b))
  then ["U"]
  else [.. | objects | select(.Type? == "CallExpr") | [.Args[]? | render] | strip | select(length > 0) | hits]
  end
| flatten | unique[] | . + "\u0000"
